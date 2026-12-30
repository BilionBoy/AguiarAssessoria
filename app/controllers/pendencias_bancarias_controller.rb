# frozen_string_literal: true

# Pendências do banco nos contratos: a operação abre e resolve, o responsável responde (resposta 14).
class PendenciasBancariasController < ApplicationController
  def index
    @ver = params[:ver].presence_in(%w[abertas resolvidas]) || 'abertas'
    base = EPendenciaBancaria.visiveis_para(current_user).includes(:responsavel, :aberta_por, e_contrato: %i[e_cliente g_banco]).recentes
    base = base.where(responsavel_id: current_user.id) if params[:minhas].present?
    @pendencias = @ver == 'abertas' ? base.em_aberto : base.where(status: 'resolvida').limit(100)
  end

  def create
    contrato = EContrato.where(e_empresa_id: current_user.e_empresa_id).find(params[:e_contrato_id])
    r = PendenciasBancarias::Abrir.call(usuario: current_user, contrato: contrato, dados: params.permit(:motivo, :lado, :detalhe, :responsavel_id))
    redirect_to e_contrato_path(contrato, anchor: 'pendencias-banco'), (r.ok? ? :notice : :alert) => (r.ok? ? 'Pendência registrada e avisada' : r.erro)
  end

  def responder
    r = PendenciasBancarias::Atualizar.responder(usuario: current_user, pendencia: pendencia, resposta: params[:resposta], anexos: params[:anexos])
    voltar(r, 'Resposta enviada')
  end

  def resolver
    voltar(PendenciasBancarias::Atualizar.resolver(usuario: current_user, pendencia: pendencia), 'Pendência resolvida')
  end

  private

  def pendencia = @pendencia ||= EPendenciaBancaria.visiveis_para(current_user).find(params[:id])

  def voltar(r, mensagem)
    destino = params[:voltar] == 'contrato' ? e_contrato_path(pendencia.e_contrato, anchor: 'pendencias-banco') : pendencias_bancarias_path
    redirect_to destino, (r.ok? ? :notice : :alert) => (r.ok? ? mensagem : r.erro)
  end

  def acesso_de_vendedor? = true
end
