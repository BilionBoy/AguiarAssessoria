class CreateEPendenciasEHistoricos < ActiveRecord::Migration[8.1]
  def change
    create_table :e_pendencias do |t|
      t.references :e_solicitacao, null: false, foreign_key: true
      t.references :e_operacao, foreign_key: true
      t.references :e_contrato, foreign_key: true
      t.references :solicitada_por, null: false, foreign_key: { to_table: :users }
      t.references :respondida_por, foreign_key: { to_table: :users }
      t.string :motivo, null: false
      t.text :detalhe
      t.text :retorno
      t.string :status, null: false, default: 'aberta'
      t.datetime :respondida_em
      t.timestamps
    end

    create_table :e_historicos do |t|
      t.references :registro, polymorphic: true, null: false
      t.references :user, foreign_key: true
      t.string :acao, null: false
      t.string :descricao
      t.datetime :created_at, null: false
    end
  end
end
