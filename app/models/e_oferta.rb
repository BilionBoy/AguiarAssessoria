# frozen_string_literal: true

# Oferta que o operador devolve na simulação; o vendedor copia para o WhatsApp (Dossiê OP-04).
class EOferta < ApplicationRecord
  include ValorMonetario

  belongs_to :e_solicitacao, inverse_of: :ofertas
  belongs_to :g_banco, optional: true
  belongs_to :g_tipo_operacao, optional: true
  belongs_to :autor, class_name: 'User'
  has_many :e_operacoes, class_name: 'EOperacao', dependent: :nullify

  valor_monetario :valor_parcela, :valor_liberado

  validates :prazo, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  def resumo
    partes = [g_banco&.nome_fantasia, g_tipo_operacao&.descricao]
    partes << ApplicationController.helpers.moeda(valor_liberado) if valor_liberado
    partes << "#{prazo}x #{ApplicationController.helpers.moeda(valor_parcela)}" if prazo && valor_parcela
    partes.compact.join(' | ')
  end
end
