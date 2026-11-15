class ContactOptions
  COUNTRIES = [
    [ "Brasil", "+55" ],
    [ "Portugal", "+351" ],
    [ "Estados Unidos", "+1" ],
    [ "Argentina", "+54" ],
    [ "Paraguai", "+595" ],
    [ "Uruguai", "+598" ],
    [ "Chile", "+56" ],
    [ "Espanha", "+34" ]
  ].freeze

  def self.country_names
    COUNTRIES.map(&:first)
  end

  def self.phone_codes
    COUNTRIES.map { |name, code| [ "#{name} (#{code})", code ] }
  end
end
