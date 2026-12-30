# frozen_string_literal: true

module Financeiro
  # Painel do financeiro: por corretor, o que há a repassar e o saldo a descontar ou creditar.
  module Resumo
    module_function

    def call(empresa_id)
      elegiveis = EContrato.where(e_empresa_id: empresa_id).elegiveis_para_fechamento
      movimentos = EMovimentoCorretor.ativos.where(e_empresa_id: empresa_id).includes(:fechamento_itens)
      User.where(e_empresa_id: empresa_id).order(:nome_completo).filter_map do |u|
        meus = elegiveis.where(user_id: u.id)
        movs = movimentos.select { |m| m.user_id == u.id && m.saldo.positive? }
        descontar = movs.select(&:desconto?).sum(&:saldo)
        creditar = movs.reject(&:desconto?).sum(&:saldo)
        next if meus.none? && descontar.zero? && creditar.zero?

        { corretor: u, contratos: meus.count, a_repassar: meus.sum(:comissao_corretor), descontar: descontar, creditar: creditar }
      end
    end
  end
end
