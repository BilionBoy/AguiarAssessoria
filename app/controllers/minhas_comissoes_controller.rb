# frozen_string_literal: true

# Extrato do próprio corretor: produção, comissão, taxa efetiva e demonstrativos; nada da promotora (resposta 6).
class MinhasComissoesController < ApplicationController
  def index
    @contratos = EContrato.where(user_id: current_user.id).where.not(comissao_corretor: nil)
                          .includes(:e_cliente, :g_banco, fechamento_itens: :e_fechamento).order(data_cadastro: :desc).limit(200)
    @fechamentos = EFechamento.pagos.where(user_id: current_user.id).recentes
    @saldo = EMovimentoCorretor.ativos.where(user_id: current_user.id).includes(:fechamento_itens, :e_contrato).em_ordem.select { |m| m.saldo.positive? }
  end

  def pdf
    fechamento = EFechamento.pagos.where(user_id: current_user.id).find(params[:id])
    r = Fechamentos::Pdf.call(fechamento)
    send_data r.registro[:arquivo], filename: r.registro[:nome], type: 'application/pdf', disposition: 'attachment'
  end

  private

  def acesso_de_vendedor? = true
end
