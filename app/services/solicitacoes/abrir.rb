# frozen_string_literal: true

module Solicitacoes
  # "+ Nova solicitação": CPF primeiro, reaproveita o cliente ou cria só com nome, CPF e convênio (OP-01).
  class Abrir
    def self.call(**) = new(**).call

    def initialize(usuario:, cpf:, atributos:, nome: nil, data_nascimento: nil)
      @usuario = usuario
      @cpf = DocumentoPessoal.digitos(cpf)
      @nome = nome.to_s.squish.upcase.presence
      @data_nascimento = data_nascimento.presence
      @atributos = so_o_que_pode_ver(atributos)
    end

    def call
      return ServiceResult.falha('CPF inválido: confira os 11 números') unless DocumentoPessoal.cpf_valido?(@cpf)

      solicitacao = nil
      erro = nil
      ESolicitacao.transaction do
        cliente = preparar_cliente
        solicitacao = ESolicitacao.new(@atributos.merge(e_empresa_id: @usuario.e_empresa_id, e_cliente: cliente,
                                                        vendedor: vendedor, status: 'aguardando'))
        aproveitar_no_cadastro(cliente, solicitacao)
        unless cliente.save && solicitacao.save
          erro = (cliente.errors.full_messages + solicitacao.errors.full_messages).uniq.join('. ')
          raise ActiveRecord::Rollback
        end
        EHistorico.registrar(solicitacao, @usuario, 'abriu', descricao_abertura(solicitacao))
      end
      erro ? ServiceResult.falha(erro, solicitacao) : ServiceResult.sucesso(solicitacao)
    end

    private

    # Origem e oferta só de pedidos que este usuário enxerga (senão viraria pedido em nome de outro).
    def so_o_que_pode_ver(atributos)
      visiveis = ESolicitacao.visiveis_para(@usuario)
      atributos = atributos.dup
      atributos[:origem_id] = nil if atributos[:origem_id].present? && !visiveis.exists?(id: atributos[:origem_id])
      return atributos if atributos[:operacoes_attributes].blank?

      ofertas = EOferta.where(e_solicitacao_id: visiveis.select(:id))
      atributos[:operacoes_attributes] = atributos[:operacoes_attributes].to_h.transform_values do |op|
        op = op.to_h.stringify_keys
        op.delete('e_oferta_id') if op['e_oferta_id'].present? && !ofertas.exists?(id: op['e_oferta_id'])
        op
      end
      atributos
    end

    # Digitação vinda de uma simulação mantém o corretor original (Dossiê T05).
    def vendedor
      origem = @atributos[:origem_id].presence && ESolicitacao.find_by(id: @atributos[:origem_id])
      origem&.vendedor || @usuario
    end

    def preparar_cliente
      cliente = ECliente.find_by(cpf: @cpf) || ECliente.new(cpf: @cpf, nome_completo: @nome,
                                                           e_empresa_id: @usuario.e_empresa_id)
      cliente.cadastro_minimo = true
      cliente.data_nascimento ||= @data_nascimento
      cliente
    end

    def aproveitar_no_cadastro(cliente, solicitacao)
      orgao = solicitacao.g_orgao
      cliente.g_orgaos << orgao if orgao && cliente.g_orgaos.exclude?(orgao)
      cliente.telefone = solicitacao.telefone_consulta if cliente.telefone.blank? && solicitacao.telefone_consulta.present?
      identificador = solicitacao.vinculos.map(&:identificador).compact_blank.first
      return if identificador.blank?

      if orgao&.codigo == GOrgao::INSS
        cliente.numero_beneficio = identificador if cliente.numero_beneficio.blank?
      elsif cliente.matricula.blank?
        cliente.matricula = identificador
      end
    end

    def descricao_abertura(solicitacao)
      texto = "#{solicitacao.tipo_nome} pedida por #{@usuario.primeiro_nome}"
      texto += ' (cliente presencial)' if solicitacao.presencial?
      texto
    end
  end
end
