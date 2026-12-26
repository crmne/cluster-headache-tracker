# Asks someone whose username is an email address to choose another. That address
# is the only way to reach them, and once the username changes we no longer have it.
class UsernameNoticesMailer < ApplicationMailer
  default from: email_address_with_name("hello@clusterheadachetracker.com", "Carmine from Cluster Headache Tracker")

  def choose_another(user)
    @deadline = User::PrivateUsername::GRACE_PERIOD.from_now.to_date

    mail to: user.username, subject: "Please choose a new username"
  end
end
