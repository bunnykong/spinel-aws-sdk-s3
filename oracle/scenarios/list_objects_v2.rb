module Scenarios
  def self.list_objects_v2(c)
    r = c.list_objects_v2(bucket: bucket, prefix: "listing/", max_keys: 1)
    check("truncated listing", r.is_truncated && !r.next_continuation_token.to_s.empty?)
    pages = [r, c.list_objects_v2(bucket: bucket, prefix: "listing/", continuation_token: r.next_continuation_token)]
    pages.each do |page|
      row("page", [status(page), page.is_truncated, page.next_continuation_token,
                   page.contents.map { |x| [x.key, x.size, x.etag, x.last_modified.utc.iso8601(9)] }])
    end
  end
end
