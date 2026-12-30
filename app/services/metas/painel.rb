# frozen_string_literal: true

module Metas
  # Meta x realizado do mês, por corretor e da empresa; a produção da gestão também conta (resposta 11).
  module Painel
    module_function

    def call(empresa_id:, mes: Date.current)
      mes = mes.beginning_of_month
      pagos = EContrato.pagos.where(e_empresa_id: empresa_id, data_pagamento: mes..mes.end_of_month)
      producao = pagos.group(:user_id).pluck(:user_id, Arel.sql('SUM(valor_total)'), Arel.sql('COUNT(*)')).to_h { |u, v, n| [u, [v.to_d, n]] }
      metas = EMeta.where(e_empresa_id: empresa_id, referencia: mes..mes.end_of_month).group(:user_id).sum(:valor_meta)
      ativos = User.ativos.where(e_empresa_id: empresa_id)
      pessoas = User.where(id: ativos.where(vende: true).select(:id)).or(User.where(id: ativos.da_gestao.select(:id)))
                    .or(User.where(id: producao.keys.compact + metas.keys.compact)).order(:nome_completo)
      linhas = pessoas.map { |u| linha(u, metas[u.id], *producao.fetch(u.id, [0.to_d, 0])) }
      meta_empresa = metas[nil] || linhas.sum { |l| l[:meta].to_d }
      { mes: mes, linhas: linhas, empresa: linha(nil, meta_empresa.positive? ? meta_empresa : nil, pagos.sum(:valor_total), pagos.count),
        meta_empresa_definida: metas.key?(nil) }
    end

    def linha(user, meta, realizado, contratos)
      pct = meta.to_d.positive? ? (realizado.to_d / meta * 100).round(1) : nil
      { user: user, meta: meta, realizado: realizado.to_d, contratos: contratos, percentual: pct }
    end
  end
end
