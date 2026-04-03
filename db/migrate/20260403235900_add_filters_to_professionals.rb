class AddFiltersToProfessionals < ActiveRecord::Migration[8.1]
  class MigrationProfessional < ApplicationRecord
    self.table_name = "professionals"
  end

  def up
    add_column :professionals, :gender, :string, default: "", null: false
    add_column :professionals, :audiences, :string, default: "", null: false
    add_index :professionals, :gender

    MigrationProfessional.reset_column_information
    MigrationProfessional.find_each do |professional|
      professional.update_columns(
        gender: infer_gender(professional.full_name),
        audiences: infer_audiences(professional).join(", ")
      )
    end
  end

  def down
    remove_index :professionals, :gender
    remove_column :professionals, :audiences
    remove_column :professionals, :gender
  end

  private

  def infer_gender(full_name)
    return "female" if full_name.to_s.start_with?("Dra.")
    return "male" if full_name.to_s.start_with?("Dr.")

    ""
  end

  def infer_audiences(professional)
    content = [ professional.specialties, professional.bio ].join(" ").downcase
    matches = []

    matches << "Adultos" if content.match?(/adult|carreira|mulheres|masculina|depressao|ansiedade|burnout|trauma|psicanalise|neuropsicologia/)
    matches << "Adolescentes" if content.match?(/adolescen|jovens|escolar/)
    matches << "Criancas" if content.match?(/infantil|crianc|escola|parental/)
    matches << "Idosos" if content.match?(/idos|envelhecimento/)
    matches << "Casais" if content.match?(/casais|relacionamentos|sexualidade|afetiv/)

    matches.presence || [ "Adultos" ]
  end
end
