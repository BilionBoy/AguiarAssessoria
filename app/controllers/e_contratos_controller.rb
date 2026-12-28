# frozen_string_literal: true

class EContratosController < ApplicationController
  before_action :set_e_contrato, only: %i[show edit update destroy pdf atualizar_status]
  before_action :somente_gestao, only: :destroy

  rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found

  def index
    @q = EContrato.ransack(params[:q])
    @base = @q.result
    respond_to do |format|
      format.html { @pagy, @e_contratos = pagy(@base.recentes_primeiro.includes(:e_cliente, :g_orgao, :g_banco, :g_status_contrato, :g_tipo_operacao)) }
      format.csv { send_data Contratos::Exportar.call(@base.recentes_primeiro), filename: "contratos_#{Date.current.strftime('%d%m%Y')}.csv", type: 'text/csv; charset=utf-8' }
    end
  end

  # Acompanhamento das propostas em andamento até o desfecho (Dossiê OP-09, tela 08).
  def andamento
    @status_filtro = params[:status_id]
    escopo = Contratos::Acompanhamento.call(empresa_id: current_user.e_empresa_id, filtros: params)
    @pagy, @contratos = pagy(escopo, limit: 25)
  end

  def atualizar_status
    dados = params.require(:atualizacao).permit(:g_status_contrato_id, :data_pagamento, :valor_comissao)
    resultado = Contratos::AtualizarStatus.call(contrato: @e_contrato, usuario: current_user, dados: dados)
    mensagem = "Proposta #{@e_contrato.numero_contrato}: #{resultado.ok? ? @e_contrato.g_status_contrato.descricao : resultado.erro}"
    if turbo_frame_request?
      return render partial: 'cartao_andamento', locals: { c: @e_contrato.reload, mensagem: mensagem, erro: !resultado.ok? },
                    status: resultado.ok? ? :ok : :unprocessable_entity
    end

    destino = params[:voltar] == 'contrato' ? e_contrato_path(@e_contrato) : andamento_e_contratos_path(request.query_parameters.except(:voltar))
    if resultado.ok?
      redirect_to destino, notice: "Proposta #{@e_contrato.numero_contrato}: #{@e_contrato.g_status_contrato.descricao}"
    else
      redirect_to destino, alert: "Proposta #{@e_contrato.numero_contrato}: #{resultado.erro}"
    end
  end

  def new
    @e_contrato = EContrato.new
  end

  def edit
  end

  def pdf
    html = render_to_string(template: 'e_contratos/pdf', layout: false)
    pdf_data = WickedPdf.new.pdf_from_string(
      html,
      page_size: 'A4',
      margin: { top: 0, bottom: 0, left: 0, right: 0 },
      enable_local_file_access: true
    )
    send_data pdf_data,
              filename: "ficha_#{@e_contrato.numero_contrato}_#{Date.today.strftime('%d%m%Y')}.pdf",
              type: 'application/pdf',
              disposition: 'inline'
  end

  def create
    @e_contrato = EContrato.new(e_contrato_params)
    @e_contrato.user        = current_user
    @e_contrato.e_empresa   = current_user.e_empresa

    if @e_contrato.save
      redirect_to e_contratos_path, notice: t('messages.created_successfully')
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @e_contrato.alterado_por = current_user
    if @e_contrato.update(e_contrato_params)
      redirect_to e_contratos_path, notice: t('messages.updated_successfully'), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @e_contrato.destroy
      redirect_to e_contratos_url, notice: t('messages.deleted_successfully')
    else
      redirect_to e_contratos_url, alert: t('messages.delete_failed_due_to_dependencies')
    end
  end

  private

  def set_e_contrato
    @e_contrato = EContrato.find_by(id: params[:id])
    redirect_to e_contratos_path, alert: t('messages.not_found') unless @e_contrato
  end

  def e_contrato_params
    permitted_attributes = EContrato.column_names.reject do |col|
      %w[deleted_at created_by updated_by user_id e_empresa_id].include?(col)
    end
    params.require(:e_contrato).permit(*permitted_attributes.map(&:to_sym), :capa_proposta)
  end

  def handle_not_found
    redirect_to e_contratos_path, alert: t('messages.not_found')
  end
end
