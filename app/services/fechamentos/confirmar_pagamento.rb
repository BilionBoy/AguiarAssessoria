# frozen_string_literal: true

module Fechamentos
  # Marca como pago só depois do pagamento de verdade; daí em diante o fechamento não muda.
  module ConfirmarPagamento
    module_function

    def call(fechamento:, usuario:, pago_em:, comprovante: nil)
      return ServiceResult.falha('Só o financeiro confirma pagamento', fechamento) unless usuario.financeiro?
      return ServiceResult.falha('Este fechamento já foi pago', fechamento) unless fechamento.rascunho?

      fechamento.with_lock do
        fechamento.assign_attributes(status: 'pago', pago_em: pago_em.presence, pago_por: usuario)
        fechamento.comprovante.attach(comprovante) if comprovante.present?
        return ServiceResult.falha(fechamento.errors.full_messages.to_sentence, fechamento) unless fechamento.save
      end
      fechamento.itens.where(tipo: 'comissao').includes(:e_contrato).find_each do |item|
        EHistorico.registrar(item.e_contrato, usuario, 'repasse_pago', "Repasse de #{ActiveSupport::NumberHelper.number_to_currency(item.valor, unit: 'R$ ', separator: ',', delimiter: '.')} pago no fechamento nº #{fechamento.numero} (#{usuario.primeiro_nome})")
      end
      ServiceResult.sucesso(fechamento)
    end
  end
end
