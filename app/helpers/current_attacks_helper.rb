module CurrentAttacksHelper
  def intensity_button_class(intensity)
    case intensity
    when 1..3 then "btn-pain-mild"
    when 4..6 then "btn-pain-moderate"
    else "btn-pain-strong"
    end
  end
end
