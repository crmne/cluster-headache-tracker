module CurrentTimeZone
  extend ActiveSupport::Concern

  included do
    before_action :set_current_time_zone
  end

  private
    def set_current_time_zone
      Current.time_zone = ActiveSupport::TimeZone[cookies[:time_zone].to_s]
      follow_time_zone if Current.time_zone && user_signed_in?
    end

    # Someone with reminders who travels gets them at the same hour there.
    def follow_time_zone
      if current_user.time_zone? && current_user.time_zone != Current.time_zone.name
        current_user.update_columns(time_zone: Current.time_zone.name)
      end
    end
end
