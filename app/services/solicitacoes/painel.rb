# frozen_string_literal: true

module Solicitacoes
  # Números da Home (tela 01): fila real por prioridade, tarefas, correções e contratos em andamento.
  module Painel
    module_function

    def call(usuario)
      abertas = ESolicitacao.where(e_empresa_id: usuario.e_empresa_id).abertas
      livres = abertas.livres
      contratos = EContrato.where(e_empresa_id: usuario.e_empresa_id)
      andamento = contratos.em_andamento
      {
        presenciais: livres.where(prioridade: 1).count,
        digitacoes: livres.where(prioridade: 2).count,
        simulacoes: livres.where(prioridade: 3).count,
        minhas_tarefas: abertas.where(operador_id: usuario.id).count,
        correcoes: EPendencia.abertas.joins(:e_solicitacao).where(e_solicitacoes: { e_empresa_id: usuario.e_empresa_id }).count,
        contratos_andamento: andamento.count,
        contratos_parados: andamento.where('COALESCE(status_atualizado_em, updated_at) < ?',
                                           Contratos::Acompanhamento::PARADA_EM_DIAS.days.ago).count
      }
    end
  end
end
