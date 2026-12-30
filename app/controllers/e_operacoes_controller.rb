# frozen_string_literal: true

# Digitação de uma operação: o operador informa a proposta e o contrato nasce em andamento.
class EOperacoesController < ApplicationController
  rescue_from ActiveRecord::RecordNotFound, with: -> { redirect_to e_solicitacoes_path, alert: 'Pedido não encontrado' }
  def digitar
    operacao = EOperacao.joins(:e_solicitacao).merge(ESolicitacao.visiveis_para(current_user)).find(params[:id])
    dados = params.require(:digitacao).permit(:numero_contrato, :g_status_contrato_id, :data_digitacao, :valor_comissao,
                                              :quantidade_parcelas, :valor_parcela, :valor_total, :data_pagamento,
                                              :capa_proposta, :g_promotora_id, :percentual_repasse)
    resultado = Operacoes::Digitar.call(operacao: operacao, usuario: current_user, dados: dados)
    if resultado.ok?
      redirect_to e_solicitacao_path(operacao.e_solicitacao), notice: "Proposta #{resultado.registro.numero_contrato} registrada como contrato em andamento"
    else
      redirect_to e_solicitacao_path(operacao.e_solicitacao, digitar: operacao.id), alert: resultado.erro
    end
  end
end
