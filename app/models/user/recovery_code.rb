# The way back in after forgetting a password, since accounts have no email
# address: a code people write down, shown once and stored only as a hash.
# Using it sets a new password and spends the code.
module User::RecoveryCode
  extend ActiveSupport::Concern

  # No 0, 1, I, L or O, which look alike on paper
  ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ".chars.freeze
  LENGTH = 16

  def recovery_code?
    recovery_code_digest.present?
  end

  def create_recovery_code
    code = Array.new(LENGTH) { ALPHABET.sample(random: SecureRandom) }.join
    update!(recovery_code_digest: Devise::Encryptor.digest(self.class, code))
    code.scan(/.{4}/).join("-")
  end

  def recover_with(code, password:, password_confirmation:)
    if recovery_code_matches?(code)
      update(password: password.to_s, password_confirmation: password_confirmation.to_s, recovery_code_digest: nil)
    else
      errors.add :base, :wrong_recovery_code
      false
    end
  end

  private
    def recovery_code_matches?(code)
      recovery_code? && Devise::Encryptor.compare(self.class, recovery_code_digest, code.to_s.upcase.gsub(/[^A-Z0-9]/, ""))
    end
end
