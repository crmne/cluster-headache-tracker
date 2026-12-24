# Preview all emails at http://localhost:3000/rails/mailers/username_notices_mailer
class UsernameNoticesMailerPreview < ActionMailer::Preview
  def choose_another
    UsernameNoticesMailer.choose_another(User.new(username: "jane@example.com"))
  end
end
