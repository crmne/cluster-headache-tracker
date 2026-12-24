# Who someone is to the help chat: a code made from their account's number, so
# their conversations stay together without saying whose diary it is. Only the
# app can work out the code, and find the account it belongs to.
module User::SupportIdentity
  extend ActiveSupport::Concern

  class_methods do
    def find_by_support_identifier(identifier)
      find_by id: ids.find { |id| support_identifier_for(id) == identifier }
    end

    def support_identifier_for(id)
      OpenSSL::HMAC.hexdigest("SHA256", Rails.application.key_generator.generate_key("support identity"), id.to_s)
    end
  end

  def support_identifier
    self.class.support_identifier_for(id)
  end
end
