namespace :usernames do
  desc "Count the accounts whose username is an email address"
  task count: :environment do
    puts "#{User.find_each.count(&:identifying_username?)} usernames are an email address, #{User.awaiting_username_notice.size} of them not written to yet"
  end

  desc "Write to everyone whose username is an email address, once (SEND=1 to really send)"
  task notify: :environment do
    waiting = User.awaiting_username_notice

    if ENV["SEND"] == "1"
      waiting.each(&:send_username_notice)
      puts "Wrote to #{waiting.size} people"
    else
      puts "Would write to #{waiting.size} people. Run again with SEND=1 to send."
    end
  end
end
