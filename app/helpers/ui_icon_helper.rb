module UiIconHelper
  def hero_icon(name, options = {})
    classes = options[:class] || ""
    title = options[:title]
    hidden = title.blank?

    svg_options = {
      xmlns: "http://www.w3.org/2000/svg",
      viewBox: "0 0 24 24",
      fill: "none",
      stroke: "currentColor",
      class: classes,
      "aria-hidden": hidden
    }

    svg_options["aria-label"] = title if title.present?

    paths =
      case name.to_sym
      when :phone
        [
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M2.25 6.75c0 8.284 6.716 15 15 15h2.25a2.25 2.25 0 0 0 2.25-2.25v-1.372c0-.516-.351-.966-.852-1.091l-4.423-1.106a1.125 1.125 0 0 0-1.173.417l-.97 1.293a1.125 1.125 0 0 1-1.21.38 12.035 12.035 0 0 1-7.143-7.143 1.125 1.125 0 0 1 .38-1.21l1.293-.97c.35-.262.51-.714.417-1.173L7.963 3.102A1.125 1.125 0 0 0 6.872 2.25H5.5A2.25 2.25 0 0 0 3.25 4.5v2.25Z")
        ]
      when :envelope
        [
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M21.75 7.5v9A2.25 2.25 0 0 1 19.5 18.75h-15A2.25 2.25 0 0 1 2.25 16.5v-9m19.5 0A2.25 2.25 0 0 0 19.5 5.25h-15A2.25 2.25 0 0 0 2.25 7.5m19.5 0v.243a2.25 2.25 0 0 1-1.07 1.921l-7.5 4.615a2.25 2.25 0 0 1-2.36 0L3.32 9.664A2.25 2.25 0 0 1 2.25 7.743V7.5")
        ]
      when :map_pin
        [
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M15 10.5a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z"),
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M19.5 10.5c0 7.142-7.5 11.25-7.5 11.25S4.5 17.642 4.5 10.5a7.5 7.5 0 1 1 15 0Z")
        ]
      when :calendar_days
        [
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M6.75 3v2.25M17.25 3v2.25M3 8.25h18M4.5 5.25h15A1.5 1.5 0 0 1 21 6.75v12A1.5 1.5 0 0 1 19.5 20.25h-15A1.5 1.5 0 0 1 3 18.75v-12a1.5 1.5 0 0 1 1.5-1.5Z"),
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M8.25 12h.008v.008H8.25V12Zm3.75 0h.008v.008H12V12Zm3.75 0h.008v.008H15.75V12Zm-7.5 3.75h.008v.008H8.25v-.008Zm3.75 0h.008v.008H12v-.008Zm3.75 0h.008v.008H15.75v-.008Z")
        ]
      when :user_circle
        [
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M17.982 18.725A7.488 7.488 0 0 0 12 15.75a7.488 7.488 0 0 0-5.982 2.975m11.964 0A9 9 0 1 0 6.018 18.725m11.964 0A8.966 8.966 0 0 1 12 21a8.966 8.966 0 0 1-5.982-2.275M15 9.75a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z")
        ]
      when :shield_check
        [
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M9 12.75 11.25 15 15 9.75"),
          tag.path("stroke-linecap": "round", "stroke-linejoin": "round", "stroke-width": "1.8", d: "M12 3.75c-2.244 1.42-4.824 2.25-7.5 2.25v5.25c0 4.278 3.16 8.236 7.5 9.75 4.34-1.514 7.5-5.472 7.5-9.75V6c-2.676 0-5.256-.83-7.5-2.25Z")
        ]
      else
        raise ArgumentError, "Unknown hero icon: #{name}"
      end

    tag.svg(safe_join(paths), **svg_options)
  end
end
