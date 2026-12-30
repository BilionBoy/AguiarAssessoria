# frozen_string_literal: true

# Fechamento com o corretor: monta, confirma o pagamento com comprovante e gera o demonstrativo (resposta 6).
class FechamentosController < ApplicationController
  before_action :somente_financeiro
  before_action :set_fechamento, only: %i[show pdf pagar destroy]

  def new
    @corretor = User.where(e_empresa_id: current_user.e_empresa_id).find(params[:corretor_id])
    @contratos = EContrato.where(e_empresa_id: current_user.e_empresa_id, user_id: @corretor.id).elegiveis_para_fechamento
                          .includes(:e_cliente, :g_banco).order(:comissao_recebida_em, :id)
    @movimentos = EMovimentoCorretor.ativos.where(user_id: @corretor.id).includes(:e_contrato, :fechamento_itens).em_ordem.select { |m| m.saldo.positive? }
  end

  def create
    corretor = User.where(e_empresa_id: current_user.e_empresa_id).find(params[:corretor_id])
    resultado = Fechamentos::Montar.call(usuario: current_user, corretor: corretor, contrato_ids: params[:contrato_ids],
                                         movimentos: params.fetch(:movimentos, {}).permit!.to_h, observacao: params[:observacao])
    return redirect_to fechamento_path(resultado.registro), notice: 'Rascunho do fechamento montado' if resultado.ok?

    redirect_to new_fechamento_path(corretor_id: corretor.id), alert: resultado.erro
  end

  def show; end

  def pdf
    r = Fechamentos::Pdf.call(@fechamento)
    send_data r.registro[:arquivo], filename: r.registro[:nome], type: 'application/pdf', disposition: 'attachment'
  end

  def pagar
    r = Fechamentos::ConfirmarPagamento.call(fechamento: @fechamento, usuario: current_user, pago_em: params[:pago_em], comprovante: params[:comprovante])
    redirect_to fechamento_path(@fechamento), (r.ok? ? { notice: 'Pagamento confirmado' } : { alert: r.erro })
  end

  def destroy
    r = Fechamentos::Descartar.call(fechamento: @fechamento, usuario: current_user)
    redirect_to (r.ok? ? financeiro_path : fechamento_path(@fechamento)), (r.ok? ? { notice: 'Rascunho descartado' } : { alert: r.erro })
  end

  private

  def acesso_de_vendedor? = current_user.financeiro?

  def set_fechamento
    @fechamento = EFechamento.where(e_empresa_id: current_user.e_empresa_id).includes(itens: [{ e_contrato: %i[e_cliente g_banco g_orgao g_tipo_operacao] }, :e_movimento_corretor]).find(params[:id])
  end
end
