# frozen_string_literal: true

module Metas
  # Meta conta valor liberado de contrato pago ao cliente, pela data de pagamento (resposta 11).
  module Realizado
    module_function

    def call(empresa_id:, mes: Date.current, user_id: nil)
      base = EContrato.pagos.where(e_empresa_id: empresa_id, data_pagamento: mes.beginning_of_month..mes.end_of_month)
      base = base.where(user_id: user_id) if user_id
      base.sum(:valor_total)
    end

    # Comissão que a promotora pagou no mês, pela data de recebimento (não pela do empréstimo).
    def comissao_recebida(empresa_id:, mes: Date.current)
      EContrato.where(e_empresa_id: empresa_id, comissao_recebida_em: mes.beginning_of_month..mes.end_of_month).sum(:valor_comissao)
    end
  end
end
