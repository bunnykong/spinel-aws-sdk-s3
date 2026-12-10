# frozen_string_literal: true

module Aws
  module S3
    module XML
      NAMESPACE = "http://s3.amazonaws.com/doc/2006-03-01/"

      def self.element(name, value)
        return "" if value.nil?
        text = value.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub("\r", "&#xD;").gsub("\n", "&#xA;")
        "<#{name}>#{text}</#{name}>"
      end

      def self.document(name, contents)
        "<#{name} xmlns=\"#{NAMESPACE}\">#{contents}</#{name}>"
      end

      def self.boolean(node, name)
        value = text(node, name)
        value && value == "true"
      end
    end

    module Types
      class XMLResult < Result
        def root = @context.http_response.root
      end

      DeletedObject = Struct.new(:key, :version_id, :delete_marker, :delete_marker_version_id)
      Error = Struct.new(:key, :version_id, :code, :message)
      Tag = Struct.new(:key, :value)
      Owner = Struct.new(:display_name, :id)
      ObjectVersion = Struct.new(:etag, :size, :storage_class, :key, :version_id, :is_latest, :last_modified,
                                 :owner, :checksum_algorithm, :checksum_type)
      DeleteMarkerEntry = Struct.new(:owner, :key, :version_id, :is_latest, :last_modified)

      class DeleteObjectsOutput < XMLResult
        def deleted
          items = []
          root.elements.each("Deleted") do |n|
            items << DeletedObject.new(XML.text(n, "Key"), XML.text(n, "VersionId"), XML.boolean(n, "DeleteMarker"),
                                       XML.text(n, "DeleteMarkerVersionId"))
          end
          items
        end

        def errors
          items = []
          root.elements.each("Error") do |n|
            items << Error.new(XML.text(n, "Key"), XML.text(n, "VersionId"), XML.text(n, "Code"), XML.text(n, "Message"))
          end
          items
        end
      end

      class ListObjectVersionsOutput < XMLResult
        def is_truncated = XML.boolean(root, "IsTruncated")
        def next_key_marker = decode_key(XML.text(root, "NextKeyMarker"))
        def next_version_id_marker = XML.text(root, "NextVersionIdMarker")

        def versions
          items = []
          root.elements.each("Version") do |n|
            algorithms = []
            n.elements.each("ChecksumAlgorithm") { |a| algorithms << a.text }
            items << ObjectVersion.new(XML.text(n, "ETag"), XML.integer(n, "Size"), XML.text(n, "StorageClass"),
                                       decode_key(XML.text(n, "Key")), XML.text(n, "VersionId"), XML.boolean(n, "IsLatest"),
                                       XML.time(n, "LastModified"), owner(n), algorithms, XML.text(n, "ChecksumType"))
          end
          items
        end

        def delete_markers
          items = []
          root.elements.each("DeleteMarker") do |n|
            items << DeleteMarkerEntry.new(owner(n), decode_key(XML.text(n, "Key")), XML.text(n, "VersionId"),
                                           XML.boolean(n, "IsLatest"), XML.time(n, "LastModified"))
          end
          items
        end

        private

        def decode_key(value)
          if value && XML.text(root, "EncodingType") == "url"
            URI.decode_www_form_component(value)
          else
            value
          end
        end

        def owner(node)
          value = node.elements["Owner"]
          value && Owner.new(XML.text(value, "DisplayName"), XML.text(value, "ID"))
        end
      end

      class PutObjectTaggingOutput < Result; end

      class GetObjectTaggingOutput < XMLResult
        def tag_set
          tags = []
          root.elements.each("TagSet/Tag") { |n| tags << Tag.new(XML.text(n, "Key"), XML.text(n, "Value")) }
          tags
        end
      end

      class ObjectPart < Checksum
        attr_reader :part_number, :size

        def initialize(node)
          super(Checksum.xml_headers(node))
          @part_number = XML.integer(node, "PartNumber")
          @size = XML.integer(node, "Size")
        end
      end

      class GetObjectAttributesParts
        def initialize(node)
          @node = node
        end

        def total_parts_count = XML.integer(@node, "PartsCount")
        def part_number_marker = XML.integer(@node, "PartNumberMarker")
        def next_part_number_marker = XML.integer(@node, "NextPartNumberMarker")
        def max_parts = XML.integer(@node, "MaxParts")
        def is_truncated = XML.boolean(@node, "IsTruncated")

        def parts
          items = []
          @node.elements.each("Part") { |n| items << ObjectPart.new(n) }
          items
        end
      end

      class GetObjectAttributesOutput < XMLResult
        def etag = XML.text(root, "ETag")
        def storage_class = XML.text(root, "StorageClass")
        def object_size = XML.integer(root, "ObjectSize")
        def delete_marker = @headers["x-amz-delete-marker"] && @headers["x-amz-delete-marker"] == "true"
        def request_charged = @headers["x-amz-request-charged"]

        def checksum
          n = root.elements["Checksum"]
          n && Checksum.new(Checksum.xml_headers(n))
        end

        def object_parts
          n = root.elements["ObjectParts"]
          n && GetObjectAttributesParts.new(n)
        end
      end
    end

    class Client
      def delete_objects(params = {})
        validate(params, %i[bucket delete])
        delete = params.fetch(:delete)
        items = delete.fetch(:objects).map do |obj|
          "<Object>" + XML.element("Key", obj.fetch(:key)) + XML.element("VersionId", obj[:version_id]) + "</Object>"
        end
        body = XML.document("Delete", items.join + XML.element("Quiet", delete[:quiet]))
        wire = @transport.request("POST", object_address(params.fetch(:bucket)), [["delete", ""]], xml_headers(body), body, true)
        Types::DeleteObjectsOutput.new(wire)
      end

      def list_object_versions(params = {})
        validate(params, %i[bucket prefix max_keys key_marker version_id_marker])
        pairs = [["versions", ""], ["encoding-type", "url"]]
        pairs += query_fields(params, prefix: "prefix", max_keys: "max-keys", key_marker: "key-marker",
                             version_id_marker: "version-id-marker")
        wire = @transport.request("GET", object_address(params.fetch(:bucket)), pairs, {}, "", true)
        Types::ListObjectVersionsOutput.new(wire)
      end

      def put_object_tagging(params = {})
        validate(params, %i[bucket key tagging version_id])
        tags = params.fetch(:tagging).fetch(:tag_set).map do |tag|
          "<Tag>" + XML.element("Key", tag.fetch(:key)) + XML.element("Value", tag.fetch(:value)) + "</Tag>"
        end
        body = XML.document("Tagging", "<TagSet>" + tags.join + "</TagSet>")
        pairs = [["tagging", ""]] + query_fields(params, version_id: "versionId")
        Types::PutObjectTaggingOutput.new(@transport.request("PUT", target(params), pairs, xml_headers(body), body, false))
      end

      def get_object_tagging(params = {})
        validate(params, %i[bucket key version_id])
        pairs = [["tagging", ""]] + query_fields(params, version_id: "versionId")
        Types::GetObjectTaggingOutput.new(@transport.request("GET", target(params), pairs, {}, "", true))
      end

      def get_object_attributes(params = {})
        validate(params, %i[bucket key object_attributes version_id])
        pairs = [["attributes", ""]] + query_fields(params, version_id: "versionId")
        headers = {"x-amz-object-attributes" => params.fetch(:object_attributes).join(", ")}
        Types::GetObjectAttributesOutput.new(@transport.request("GET", target(params), pairs, headers, "", true))
      end

      private

      def xml_headers(body)
        {"content-type" => "application/xml", "content-md5" => Base64.strict_encode64(OpenSSL::Digest::MD5.digest(body))}
      end
    end
  end
end
