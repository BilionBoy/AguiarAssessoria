# frozen_string_literal: true

class CreateOperacaoFase2 < ActiveRecord::Migration[8.1]
  def change
    add_column :e_solicitacao_vinculos, :pensionista, :boolean, null: false, default: false
    add_column :e_solicitacao_vinculos, :instituidor, :string

    create_table :e_lotes do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :vendedor, null: false, foreign_key: { to_table: :users }
      t.references :g_orgao, null: false, foreign_key: true
      t.text :observacao
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end

    create_table :e_lote_itens do |t|
      t.references :e_lote, null: false, foreign_key: true
      t.references :e_solicitacao, foreign_key: true
      t.integer :linha, null: false
      t.string :cpf, null: false
      t.string :nome
      t.string :identificador
      t.string :especie
      t.string :status, null: false, default: 'pronto'
      t.string :mensagem
      t.timestamps
    end
    add_index :e_lote_itens, %i[e_lote_id cpf], unique: true
    add_reference :e_solicitacoes, :e_lote, foreign_key: true

    create_table :e_pendencias_bancarias do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :e_contrato, null: false, foreign_key: true
      t.references :aberta_por, null: false, foreign_key: { to_table: :users }
      t.references :responsavel, null: false, foreign_key: { to_table: :users }
      t.references :resolvida_por, foreign_key: { to_table: :users }
      t.string :motivo, null: false
      t.string :lado, null: false
      t.text :detalhe, null: false
      t.text :resposta
      t.string :status, null: false, default: 'aberta'
      t.datetime :respondida_em
      t.datetime :resolvida_em
      t.timestamps
    end
    add_index :e_pendencias_bancarias, %i[responsavel_id status]

    create_table :e_expedientes do |t|
      t.references :e_empresa, null: false, foreign_key: true, index: { unique: true }
      t.string :hora_inicio, null: false, default: '08:00'
      t.string :hora_fim, null: false, default: '19:00'
      t.boolean :sabado, null: false, default: false
      t.boolean :domingo, null: false, default: false
      t.timestamps
    end

    create_table :e_modos_especiais do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :criado_por, null: false, foreign_key: { to_table: :users }
      t.references :encerrado_por, foreign_key: { to_table: :users }
      t.string :motivo, null: false
      t.bigint :g_orgao_ids, array: true, null: false, default: []
      t.datetime :inicio_em, null: false
      t.datetime :fim_em, null: false
      t.string :hora_inicio, null: false
      t.string :hora_fim, null: false
      t.boolean :sabado, null: false, default: true
      t.boolean :domingo, null: false, default: false
      t.datetime :encerrado_em
      t.timestamps
    end
  end
end
