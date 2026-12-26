require "test_helper"

class MailDeliveryJobTest < ActiveJob::TestCase
  class UnreachableMailer < ApplicationMailer
    def greeting
      raise Net::ReadTimeout
    end
  end

  test "retries when the mail server times out" do
    assert_enqueued_jobs 1, only: MailDeliveryJob do
      MailDeliveryJob.perform_now(UnreachableMailer.name, "greeting", "deliver_now", args: [])
    end
  end
end
