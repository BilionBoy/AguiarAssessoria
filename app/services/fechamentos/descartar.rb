# frozen_string_literal: true

module Fechamentos
  # Rascunho pode ser descartado; as comissões e saldos voltam a ficar disponíveis.
  module Descartar
    module_function

    def call(fechamento:, usuario:)
      return ServiceResult.falha('Só o financeiro descarta fechamento', fechamento) unless usuario.financeiro?
      return ServiceResult.falha('Fechamento pago não se descarta: registre um ajuste à parte', fechamento) if fechamento.pago?

      fechamento.destroy!
      ServiceResult.sucesso(fechamento)
    end
  end
end
