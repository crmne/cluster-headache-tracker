module LayoutHelper
  def static_page?
    static_page_paths.include?(request.path)
  end

  def full_width_static_page?
    full_width_static_page_paths.include?(request.path)
  end

  def form_page?
    current_page?(new_headache_log_path) ||
    current_page?(current_attack_path) ||
    (controller_name == "headache_logs" && action_name == "edit") ||
    (controller_name.in?(%w[ medications medication_doses ]) && action_name.in?(%w[ new edit create update ]))
  end

  def native_app_form_page?
    hotwire_native_app? && form_page?
  end

  # A tab's first page in the Android app, which floats its tabs and New log
  # over the page: the page leaves room for them under its last row.
  def native_tab_page?
    android_native_app? && native_app_with_tabs? && native_tab_pages[controller_path]&.include?(action_name)
  end

  NATIVE_TAB_PAGES = {
    "headache_logs" => %w[ index ],
    "charts" => %w[ index ],
    "users/settings" => %w[ show ]
  }.freeze

  private
    def native_tab_pages
      if native_app_with_medications_tab?
        NATIVE_TAB_PAGES.merge("medications" => %w[ index ])
      else
        NATIVE_TAB_PAGES.merge("feedback" => %w[ new show thank_you ])
      end
    end

    def static_page_paths
      full_width_static_page_paths + [
        imprint_path,
        privacy_policy_path,
        delete_account_path
      ]
    end

    def full_width_static_page_paths
      [
        root_path,
        faq_path,
        neurologist_path,
        cluster_headache_diary_path,
        cluster_headache_diary_template_path,
        headache_diary_for_neurologist_path,
        cluster_headache_oxygen_documentation_path,
        sample_report_path,
        cluster_headache_app_path,
        open_source_headache_tracker_path
      ]
    end
end
