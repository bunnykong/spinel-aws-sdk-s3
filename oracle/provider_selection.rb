# frozen_string_literal: true

require_relative "versions"

# Observe the real SDK credential chain before a selected provider can do I/O.
class SelectedCredentialProvider < StandardError; end

[Aws::AssumeRoleWebIdentityCredentials, Aws::AssumeRoleCredentials, Aws::SSOCredentials,
 Aws::ECSCredentials, Aws::InstanceProfileCredentials].each do |provider|
  provider.define_singleton_method(:new) { |*args, **options| raise SelectedCredentialProvider, name }
end
