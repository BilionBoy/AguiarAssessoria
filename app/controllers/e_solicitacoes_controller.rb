# frozen_string_literal: true

# Central de solicitações (ADR-001): o vendedor pede, o operador assume e responde ou digita.
class ESolicitacoesController < ApplicationController
  before_action :set_solicitacao, only: %i[show pdf assumir devolver responder cancelar]
  before_action :exigir_operador, only: %i[fila assumir devolver responder]

  def index
    @filtro = params[:status].presence_in(%w[abertas encerradas todas]) || 'abertas'
    escopo = ESolicitacao.visiveis_para(current_user).includes(:e_cliente, :g_orgao, :vendedor, :operador)
    escopo = filtrar(escopo)
    @pagy, @solicitacoes = pagy(escopo.recentes_primeiro, limit: 20)
    @correcoes = EPendencia.abertas.joins(:e_solicitacao).merge(ESolicitacao.visiveis_para(current_user))
                           .where(e_solicitacoes: { vendedor_id: current_user.id }).includes(e_solicitacao: :e_cliente)
  end

  def fila
    @fila = ESolicitacao.where(e_empresa_id: current_user.e_empresa_id).abertas.na_ordem_da_fila
                        .includes(:e_cliente, :g_orgao, :vendedor, :operador, :operacoes, :pendencias)
    render partial: 'fila', locals: { fila: @fila } if params[:parcial].present?
  end

  # PDF da simulação para o vendedor mandar ao cliente (todas as ofertas ou só uma).
  def pdf
    resultado = Solicitacoes::PdfOferta.call(@solicitacao, oferta_id: params[:oferta_id])
    return redirect_to e_solicitacao_path(@solicitacao), alert: resultado.erro unless resultado.ok?

    send_data resultado.registro[:arquivo], filename: resultado.registro[:nome], type: 'application/pdf', disposition: 'attachment'
  end

  def avisos
    render json: Solicitacoes::Avisos.call(current_user, desde: params[:desde].to_i, inicio: params[:inicio].present?)
  end

  def new
    @cpf = DocumentoPessoal.digitos(params[:cpf])
    @oferta = oferta_de_origem
    @cpf = @oferta.e_solicitacao.e_cliente.cpf if @oferta
    return if @cpf.blank?

    @cpf_invalido = !DocumentoPessoal.cpf_valido?(@cpf)
    @cliente = ECliente.find_by(cpf: @cpf) unless @cpf_invalido
    @solicitacao = nova_solicitacao
  end

  def create
    resultado = Solicitacoes::Abrir.call(usuario: current_user, cpf: params[:cpf], nome: params[:nome],
                                         data_nascimento: params[:data_nascimento], atributos: solicitacao_params)
    if resultado.ok?
      redirect_to e_solicitacao_path(resultado.registro), notice: 'Pedido enviado para a fila'
    else
      @cpf = DocumentoPessoal.digitos(params[:cpf])
      @cliente = ECliente.find_by(cpf: @cpf)
      @nome = params[:nome]
      @solicitacao = resultado.registro || ESolicitacao.new(solicitacao_params)
      @erro = resultado.erro
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @historicos = @solicitacao.historicos.includes(:user)
  end

  def assumir
    responder_com Solicitacoes::Assumir.call(@solicitacao, current_user), 'Pedido assumido. Ele é seu agora.'
  end

  def devolver
    resultado = Solicitacoes::Devolver.call(@solicitacao, current_user)
    return redirect_to fila_e_solicitacoes_path, notice: 'Pedido devolvido à fila' if resultado.ok?

    redirect_to e_solicitacao_path(@solicitacao), alert: resultado.erro
  end

  def responder
    responder_com Solicitacoes::Responder.call(@solicitacao, current_user, resposta_params), 'Resposta enviada ao vendedor'
  end

  def cancelar
    responder_com Solicitacoes::Cancelar.call(@solicitacao, current_user, params[:motivo]), 'Pedido cancelado'
  end

  private

  def acesso_de_vendedor?
    true
  end

  def exigir_operador
    redirect_to e_solicitacoes_path, alert: 'Essa ação é da operação' unless current_user.operador?
  end

  def set_solicitacao
    @solicitacao = ESolicitacao.visiveis_para(current_user).find_by(id: params[:id])
    redirect_to e_solicitacoes_path, alert: 'Pedido não encontrado' unless @solicitacao
  end

  def responder_com(resultado, mensagem)
    if resultado.ok?
      redirect_to e_solicitacao_path(@solicitacao), notice: mensagem
    else
      redirect_to e_solicitacao_path(@solicitacao), alert: resultado.erro
    end
  end

  def filtrar(escopo)
    escopo = case @filtro
             when 'abertas' then escopo.abertas
             when 'encerradas' then escopo.where.not(status: ESolicitacao::ABERTOS)
             else escopo
             end
    escopo = escopo.where(tipo: params[:tipo]) if ESolicitacao::TIPOS.key?(params[:tipo])
    escopo = escopo.where(vendedor_id: params[:vendedor_id]) if params[:vendedor_id].present? && current_user.operador?
    termo = params[:busca].to_s.strip
    return escopo if termo.blank?

    digitos = DocumentoPessoal.digitos(termo)
    if termo.match?(/\A[\d.\-\s]+\z/) && digitos.present?
      escopo.joins(:e_cliente).where('e_clientes.cpf LIKE ?', "%#{digitos}%")
    else
      escopo.joins(:e_cliente).where('e_clientes.nome_completo ILIKE ?', "%#{ESolicitacao.sanitize_sql_like(termo)}%")
    end
  end

  def oferta_de_origem
    return if params[:oferta_id].blank?

    EOferta.joins(:e_solicitacao).merge(ESolicitacao.visiveis_para(current_user)).find_by(id: params[:oferta_id])
  end

  def nova_solicitacao
    if @oferta
      origem = @oferta.e_solicitacao
      s = ESolicitacao.new(tipo: ESolicitacao::DIGITACAO, g_orgao: origem.g_orgao, origem: origem)
      s.operacoes.build(e_oferta: @oferta, g_orgao: origem.g_orgao, g_banco: @oferta.g_banco,
                        g_tipo_operacao: @oferta.g_tipo_operacao, produto: @oferta.produto, prazo: @oferta.prazo,
                        valor_parcela: @oferta.valor_parcela, valor_liberado: @oferta.valor_liberado)
      s
    else
      s = ESolicitacao.new(tipo: params[:tipo].presence_in(ESolicitacao::TIPOS.keys) || ESolicitacao::SIMULACAO)
      s.vinculos.build
      s.operacoes.build
      s
    end
  end

  def solicitacao_params
    params.require(:e_solicitacao).permit(
      :tipo, :g_orgao_id, :presencial, :observacao, :telefone_consulta, :contracheque, :origem_id,
      g_banco_ids: [],
      vinculos_attributes: %i[identificador especie margem_disponivel margem_cartao margem_beneficio _destroy],
      operacoes_attributes: %i[e_oferta_id g_orgao_id g_tipo_operacao_id g_banco_id produto prazo valor_parcela
                               valor_liberado observacao _destroy]
    ).to_h.symbolize_keys
  end

  def resposta_params
    permitido = params.fetch(:resposta, {}).permit(
      :texto, anexos_resposta: [],
      ofertas: %i[g_banco_id g_tipo_operacao_id produto prazo valor_parcela valor_liberado observacao]
    ).to_h
    { resposta: permitido['texto'], anexos_resposta: permitido['anexos_resposta']&.compact_blank,
      ofertas: permitido.fetch('ofertas', {}).values }
  end
end
