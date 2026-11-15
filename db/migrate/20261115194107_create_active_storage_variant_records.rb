class CreateActiveStorageVariantRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :active_storage_variant_records do |t|
      t.references :blob, null: false, index: false, foreign_key: { to_table: :active_storage_blobs }
      t.string :variation_digest, null: false
    end

    add_index :active_storage_variant_records, %i[blob_id variation_digest],
              name: :index_active_storage_variant_records_uniqueness, unique: true
  end
end
