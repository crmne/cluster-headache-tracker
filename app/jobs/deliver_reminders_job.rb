class DeliverRemindersJob < ApplicationJob
  def perform
    Reminder.deliver_due if PushSubscription.available?
  end
end
