# frozen_string_literal: true

# Painel do financeiro: o que repassar a cada corretor, fechamentos e comissões que faltam (resposta 6).
class FinanceiroController < ApplicationController
  before_action :somente_financeiro

  def index
    empresa = current_user.e_empresa_id
    @resumo = Financeiro::Resumo.call(empresa)
    @fechamentos = EFechamento.where(e_empresa_id: empresa).includes(:user).recentes.limit(15)
    @aguardando = EContrato.pagos.where(e_empresa_id: empresa).where('valor_comissao IS NULL OR comissao_recebida_em IS NULL')
                           .includes(:e_cliente, :g_promotora, :user).order(:data_pagamento).limit(20)
  end

  private

  def acesso_de_vendedor? = current_user.financeiro?
end
