class CreateESolicitacoes < ActiveRecord::Migration[8.1]
  def change
    create_table :e_solicitacoes do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :e_cliente, null: false, foreign_key: true
      t.references :g_orgao, foreign_key: true
      t.references :vendedor, null: false, foreign_key: { to_table: :users }
      t.references :operador, foreign_key: { to_table: :users }
      t.references :origem, foreign_key: { to_table: :e_solicitacoes }
      t.string :tipo, null: false
      t.string :status, null: false, default: 'aguardando'
      t.boolean :presencial, null: false, default: false
      t.integer :prioridade, null: false, default: 3
      t.string :telefone_consulta
      t.text :observacao
      t.text :resposta
      t.text :motivo_cancelamento
      t.datetime :assumida_em
      t.datetime :concluida_em
      t.datetime :entrou_na_fila_em, null: false
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :e_solicitacoes, %i[status prioridade entrou_na_fila_em], name: 'index_e_solicitacoes_fila'

    create_table :e_solicitacao_vinculos do |t|
      t.references :e_solicitacao, null: false, foreign_key: true
      t.string :identificador
      t.string :especie
      t.decimal :margem_disponivel, precision: 12, scale: 2
      t.decimal :margem_cartao, precision: 12, scale: 2
      t.decimal :margem_beneficio, precision: 12, scale: 2
      t.timestamps
    end

    create_table :e_solicitacoes_g_bancos, id: false do |t|
      t.references :e_solicitacao, null: false, foreign_key: true, index: false
      t.references :g_banco, null: false, foreign_key: true
    end
    add_index :e_solicitacoes_g_bancos, %i[e_solicitacao_id g_banco_id], unique: true, name: 'index_e_solicitacoes_g_bancos_unico'
  end
end
