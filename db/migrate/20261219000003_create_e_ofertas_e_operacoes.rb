class CreateEOfertasEOperacoes < ActiveRecord::Migration[8.1]
  def change
    create_table :e_ofertas do |t|
      t.references :e_solicitacao, null: false, foreign_key: true
      t.references :g_banco, foreign_key: true
      t.references :g_tipo_operacao, foreign_key: true
      t.references :autor, null: false, foreign_key: { to_table: :users }
      t.string :produto
      t.integer :prazo
      t.decimal :valor_parcela, precision: 12, scale: 2
      t.decimal :valor_liberado, precision: 12, scale: 2
      t.text :observacao
      t.timestamps
    end

    create_table :e_operacoes do |t|
      t.references :e_solicitacao, null: false, foreign_key: true
      t.references :e_oferta, foreign_key: true
      t.references :g_orgao, foreign_key: true
      t.references :g_tipo_operacao, null: false, foreign_key: true
      t.references :g_banco, null: false, foreign_key: true
      t.references :e_contrato, foreign_key: true
      t.string :produto
      t.integer :prazo
      t.decimal :valor_parcela, precision: 12, scale: 2
      t.decimal :valor_liberado, precision: 12, scale: 2
      t.text :observacao
      t.string :status, null: false, default: 'aguardando'
      t.timestamps
    end
  end
end
