class CurrentAttacks::PainReadingsController < ApplicationController
  before_action :authenticate_user!
  allow_with_identifying_username

  def create
    if attack = current_user.current_attack
      redirect_to current_attack_url, status: :see_other, **outcome_of(attack.record_pain(params[:intensity]))
    else
      redirect_to current_attack_url, alert: t("current_attacks.destroy.nothing_ongoing"), status: :see_other
    end
  end

  private
    def outcome_of(recorded)
      recorded ? {} : { alert: t("current_attacks.create.invalid_intensity") }
    end
end
