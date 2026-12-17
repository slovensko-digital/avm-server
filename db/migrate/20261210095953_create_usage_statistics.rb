class CreateUsageStatistics < ActiveRecord::Migration[8.1]
  def change
    # One row per uploaded document, without anything about its content or the person
    create_table :document_statistics, id: :uuid do |t|
      t.datetime :created_at, null: false
      t.string :source, null: false
      t.string :mime_type, null: false
      t.string :level
      t.string :container
    end

    # One row per signature, linked to its upload
    create_table :signature_statistics, id: :uuid do |t|
      t.references :document_statistic, type: :uuid, null: false, foreign_key: true
      t.datetime :created_at, null: false
      t.string :level
    end

    # The document points to its statistic only while it exists, so nothing links the statistic to it afterwards
    add_reference :documents, :document_statistic, type: :uuid, foreign_key: true
  end
end
