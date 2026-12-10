# frozen_string_literal: true

class EContrato < ApplicationRecord
  include ValorMonetario

  belongs_to :e_empresa
  belongs_to :e_cliente
  belongs_to :g_margem_tipo, optional: true
  belongs_to :g_banco
  belongs_to :g_status_contrato
  belongs_to :g_tipo_operacao
  belongs_to :g_orgao
  belongs_to :user, class_name: 'User', foreign_key: 'user_id'

  has_one_attached :capa_proposta

  valor_monetario :valor_total, :valor_parcela, :valor_comissao

  scope :recentes_primeiro, -> { order(created_at: :desc, id: :desc) }

  validates :quantidade_parcelas, presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :numero_contrato,     presence: true
  validates :valor_total,         presence: true, numericality: { greater_than: 0 }
  validates :valor_parcela,       presence: true, numericality: { greater_than: 0 }
  validates :valor_comissao,      numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :data_pagamento,      presence: true
  validates :data_cadastro,       presence: true
end
