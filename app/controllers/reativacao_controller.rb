# frozen_string_literal: true

# Simulações que não viraram negócio, com filtros para voltar a oferecer (resposta 9).
class ReativacaoController < ApplicationController
  FILTROS = %i[g_orgao_id de ate vendedor_id classificacao].freeze

  def index
    @filtros = params.permit(*FILTROS).to_h.symbolize_keys
    @pagy, @simulacoes = pagy(Solicitacoes::Reativaveis.call(usuario: current_user, filtros: @filtros), limit: 30)
    @contatos = Solicitacoes::Reativaveis.ultimos_contatos(@simulacoes.map(&:id))
    @orgaos = GOrgao.order(:descricao)
    @vendedores = User.where(e_empresa_id: current_user.e_empresa_id, vende: true).order(:nome_completo) if current_user.gestao?
  end

  private

  def acesso_de_vendedor? = true
end
