def upsert_professional!(attrs)
  user = User.find_or_initialize_by(email: attrs.fetch(:email))
  user.full_name = attrs.fetch(:full_name)
  user.role = :professional
  user.password = attrs.fetch(:password) if user.new_record?
  user.password_confirmation = attrs.fetch(:password) if user.new_record?

  user.build_professional if user.professional.blank?
  professional = user.professional
  professional.full_name = attrs.fetch(:full_name)
  professional.crp = attrs.fetch(:crp)
  professional.phone = attrs.fetch(:phone)
  professional.location = attrs.fetch(:location)
  professional.bio = attrs.fetch(:bio)
  professional.specialties = attrs.fetch(:specialties)
  professional.audiences = attrs.fetch(:audiences)
  professional.gender = attrs.fetch(:gender)
  professional.session_price_cents = attrs.fetch(:session_price_cents)
  professional.published = true

  user.save!

  attach_seed_photo!(user.professional, attrs.fetch(:email))
  ensure_default_schedule_for!(user.professional)
end

def attach_seed_photo!(person, email)
  path = Rails.root.join("db/seeds/photos/#{email.split("@").first}.png")
  return if person.photo.attached? || !path.exist?

  person.photo.attach(io: path.open, filename: path.basename.to_s, content_type: "image/png")
end

def ensure_default_schedule_for!(professional)
  (1..5).each do |weekday|
    schedule = professional.professional_schedules.find_or_initialize_by(weekday: weekday)
    schedule.starts_at = "07:00"
    schedule.ends_at = "18:00"
    schedule.slot_duration_minutes = 60
    schedule.break_duration_minutes = 15
    schedule.lunch_starts_at = "12:00"
    schedule.lunch_ends_at = "13:00"
    schedule.active = true
    schedule.save!
  end
end

default_password = ENV.fetch("SEED_PROFESSIONAL_PASSWORD", "123456")

professionals = [
  {
    full_name: "Dra. Juliana Prado",
    email: "juliana.profissional@example.com",
    crp: "CRP 06/123456",
    phone: "11991234567",
    location: "Sao Paulo, SP",
    bio: "Psicologa clinica com foco em ansiedade, burnout e transicoes de carreira. Atende com TCC.",
    specialties: "Ansiedade, Burnout, TCC, Transicao de carreira",
    audiences: "Adultos",
    gender: "female",
    session_price_cents: 18000
  },
  {
    full_name: "Dra. Helena Albuquerque",
    email: "helena.neuro@example.com",
    crp: "CRP 06/778811",
    phone: "11995550101",
    location: "Belo Horizonte, MG",
    bio: "Neuropsicologa e psicoterapeuta com experiencia em avaliacao cognitiva e reabilitacao emocional.",
    specialties: "Neuropsicologia, Memoria, Atencao, Reabilitacao cognitiva",
    audiences: "Adultos, Idosos",
    gender: "female",
    session_price_cents: 26000
  },
  {
    full_name: "Dr. Thiago Vasconcelos",
    email: "thiago.tcc@example.com",
    crp: "CRP 06/882244",
    phone: "11995550202",
    location: "Santos, SP",
    bio: "Psicologo com atuacao em TCC para ansiedade, crises de panico e procrastinacao.",
    specialties: "TCC, Ansiedade, Panico, Procrastinacao",
    audiences: "Adultos, Adolescentes",
    gender: "male",
    session_price_cents: 19000
  },
  {
    full_name: "Dra. Beatriz Monteiro",
    email: "beatriz.infantil@example.com",
    crp: "CRP 06/991155",
    phone: "11995550303",
    location: "Curitiba, PR",
    bio: "Psicologa infantil e orientadora parental, com foco em desenvolvimento socioafetivo.",
    specialties: "Psicologia infantil, Orientacao parental, Regulacao emocional",
    audiences: "Criancas, Adolescentes",
    gender: "female",
    session_price_cents: 21000
  },
  {
    full_name: "Dr. Lucas Ferraz",
    email: "lucas.casais@example.com",
    crp: "CRP 06/113355",
    phone: "11995550404",
    location: "Rio de Janeiro, RJ",
    bio: "Psicoterapeuta focado em terapia de casais e reconstrucao de vinculos afetivos.",
    specialties: "Terapia de casais, Relacionamentos, Comunicacao",
    audiences: "Adultos, Casais",
    gender: "male",
    session_price_cents: 24000
  },
  {
    full_name: "Dra. Renata Siqueira",
    email: "renata.trauma@example.com",
    crp: "CRP 06/224466",
    phone: "11995550505",
    location: "Recife, PE",
    bio: "Psicologa clinica com foco em trauma, luto e violencias psicologicas.",
    specialties: "Trauma, Luto, Violencia psicologica, EMDR",
    audiences: "Adultos",
    gender: "female",
    session_price_cents: 23000
  }
]

professionals.each do |attrs|
  upsert_professional!(attrs.merge(password: default_password))
end
