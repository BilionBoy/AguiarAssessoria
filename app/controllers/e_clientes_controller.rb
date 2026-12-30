# frozen_string_literal: true

class EClientesController < ApplicationController
  before_action :set_e_cliente, only: %i[show edit update destroy]
  before_action :somente_gestao, only: :destroy

  rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found

  def index
    @q = current_user.e_empresa.e_clientes.ransack(filtros_da_busca)
    @pagy, @e_clientes = pagy(@q.result.em_ordem_alfabetica)
  end

  def new
    @e_cliente = ECliente.new
  end

  def edit
  end

  def create
    @e_cliente = current_user.e_empresa.e_clientes.new(e_cliente_params)

    if @e_cliente.save
      redirect_to e_clientes_path, notice: t('messages.created_successfully')
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @e_cliente.update(e_cliente_params)
      redirect_to (current_user.operador? ? e_clientes_path : e_solicitacoes_path), notice: t('messages.updated_successfully'), status: :see_other
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def verificar_cpf
    r = Clientes::VerificarCpf.call(cpf: params[:cpf], ignorar_id: params[:id])
    render json: { ok: r.ok?, mensagem: r.erro }
  end

  def destroy
    if @e_cliente.destroy
      redirect_to e_clientes_url, notice: t('messages.deleted_successfully')
    else
      redirect_to e_clientes_url, alert: t('messages.delete_failed_due_to_dependencies')
    end
  end

  private

  def e_cliente_params
    # Nunca por formulário: chaves e controle. Vendedor também não troca CPF nem status do cliente.
    bloqueadas = %w[id e_empresa_id created_at updated_at deleted_at created_by updated_by]
    bloqueadas += %w[cpf g_status_cliente_id] unless current_user.operador?
    scalar_cols = ECliente.column_names - bloqueadas

    params.require(:e_cliente).permit(
      scalar_cols.map(&:to_sym),
      :comprovante_residencia,
      :foto_contracheque,
      :documento_identificacao,
      outros_documentos: [],
      g_orgao_ids: []
    )
  end

  # CPF digitado com máscara ("554.540.386-87") procura do jeito que está gravado: só números.
  def filtros_da_busca
    filtros = params.fetch(:q, {}).permit(:nome_completo_or_cpf_cont, :s).to_h
    termo = filtros['nome_completo_or_cpf_cont'].to_s
    filtros['nome_completo_or_cpf_cont'] = DocumentoPessoal.digitos(termo) if termo.match?(/\A[\d.\-\s]+\z/)
    filtros
  end

  def set_e_cliente
    escopo = current_user.e_empresa.e_clientes
    escopo = escopo.where(id: ESolicitacao.do_vendedor(current_user).select(:e_cliente_id)) unless current_user.operador?
    @e_cliente = escopo.find_by(id: params[:id])
    redirect_to (current_user.operador? ? e_clientes_path : e_solicitacoes_path), alert: t('messages.not_found') unless @e_cliente
  end

  # Vendedor completa o cadastro dos clientes que ele atende (Dossiê OP-02); lista e exclusão são da operação.
  def acesso_de_vendedor?
    %w[show edit update].include?(action_name)
  end

  def handle_not_found
    redirect_to e_clientes_path, alert: t('messages.not_found')
  end
end
