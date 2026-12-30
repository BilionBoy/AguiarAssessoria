# frozen_string_literal: true

module Contratos
  # Atualização rápida do acompanhamento: status, pagamento e comissão, sem abrir a ficha (OP-09).
  class AtualizarStatus
    def self.call(contrato:, usuario:, dados:)
      return ServiceResult.falha('Só o operador atualiza contratos', contrato) unless usuario.operador?

      dados = dados.to_h.symbolize_keys
      antes = contrato.g_status_contrato&.descricao
      campos = usuario.ve_comissao_promotora_efetivo? ? %i[g_status_contrato_id data_pagamento valor_comissao] : %i[g_status_contrato_id data_pagamento]
      contrato.assign_attributes(dados.slice(*campos).compact_blank)
      contrato.status_atualizado_em = Time.current
      contrato.status_atualizado_por = usuario
      contrato.alterado_por = usuario
      return ServiceResult.falha(contrato.errors.full_messages.join('. '), contrato) unless contrato.save

      depois = contrato.g_status_contrato&.descricao
      descricao = antes == depois ? "Atualizado por #{usuario.primeiro_nome}" : "#{antes} → #{depois} (#{usuario.primeiro_nome})"
      EHistorico.registrar(contrato, usuario, 'status', descricao)
      ServiceResult.sucesso(contrato)
    end
  end
end
