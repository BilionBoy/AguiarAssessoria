# frozen_string_literal: true

# Campos que passam a ser exigidos conforme o convênio marcado, pelo código fixo do convênio.
module ValidacoesPorOrgao
  extend ActiveSupport::Concern

  included do
    # Cliente criado pela "Nova solicitação": só nome, CPF e convênio; o resto vem na venda.
    attr_accessor :cadastro_minimo

    validate :validacoes_por_orgao
  end

  private

  def validacoes_por_orgao
    return if cadastro_minimo

    codigos = g_orgaos.map(&:codigo)
    validar_inss! if codigos.include?(GOrgao::INSS)
  end

  def validar_inss!
    errors.add(:numero_beneficio, :blank) if numero_beneficio.blank?
    errors.add(:g_tipo_beneficio, :blank) if g_tipo_beneficio_id.blank?
  end
end
