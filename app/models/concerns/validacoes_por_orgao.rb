# frozen_string_literal: true

# Campos que passam a ser exigidos conforme o convênio marcado, pelo código fixo do convênio.
module ValidacoesPorOrgao
  extend ActiveSupport::Concern

  included do
    validate :validacoes_por_orgao
  end

  private

  def validacoes_por_orgao
    codigos = g_orgaos.map(&:codigo)
    validar_gov_ro! if codigos.include?(GOrgao::GOV_RO)
    validar_inss! if codigos.include?(GOrgao::INSS)
  end

  def validar_gov_ro!
    errors.add(:data_admissao, :blank) if data_admissao.blank?
  end

  def validar_inss!
    errors.add(:numero_beneficio, :blank) if numero_beneficio.blank?
    errors.add(:g_tipo_beneficio, :blank) if g_tipo_beneficio_id.blank?
  end
end
