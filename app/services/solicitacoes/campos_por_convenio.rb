# frozen_string_literal: true

module Solicitacoes
  # O que cada convênio pede na simulação (Dossiê seção 03). A tela e o servidor usam a mesma regra.
  module CamposPorConvenio
    REGRAS = {
      'gov_ro' => { vinculo: 'Matrícula', obrigatorio: true, margens: true },
      'pref_pvh' => { vinculo: 'Matrícula', obrigatorio: true, margens: true },
      'ipam_pvh' => { vinculo: 'Matrícula', obrigatorio: true },
      'inss' => { vinculo: 'NB (número do benefício)', obrigatorio: true, especie: true, varios: true, margens: true },
      'federal' => { vinculo: 'Matrícula / SIAPE', obrigatorio: true, margens: true, pensionista: true },
      'antecipacao_fgts' => { telefone: true, nascimento: true, bancos: true },
      'credito_trabalhador' => { telefone: true },
      'outros' => { vinculo: 'Matrícula (opcional)', obrigatorio: false }
    }.freeze
    # Convênio novo, fora do catálogo: só a observação explica o pedido.
    SO_OBSERVACAO = { observacao_obrigatoria: true }.freeze

    module_function

    def para(orgao)
      REGRAS.fetch(orgao&.codigo.to_s, SO_OBSERVACAO)
    end

    def para_tela
      GOrgao.na_ordem.to_h { |o| [o.id, para(o)] }
    end

    def validar(solicitacao)
      regra = para(solicitacao.g_orgao)
      vinculos = solicitacao.vinculos.reject(&:marked_for_destruction?)
      erros = solicitacao.errors

      if regra[:obrigatorio] && vinculos.none? { |v| v.identificador.present? }
        erros.add(:base, "Informe #{regra[:vinculo]}")
      end
      erros.add(:base, 'Informe a espécie do benefício') if regra[:especie] && vinculos.any? { |v| v.especie.blank? }
      if regra[:pensionista] && vinculos.any? { |v| v.pensionista? && v.instituidor.blank? }
        erros.add(:base, 'Pensionista: informe o instituidor da pensão')
      end
      erros.add(:base, 'Informe o telefone do cliente') if regra[:telefone] && solicitacao.telefone_consulta.blank?
      if regra[:nascimento] && solicitacao.e_cliente&.data_nascimento.blank?
        erros.add(:base, 'Informe a data de nascimento')
      end
      erros.add(:base, 'Marque ao menos um banco autorizado') if regra[:bancos] && solicitacao.g_bancos.empty?
      if regra[:observacao_obrigatoria] && solicitacao.observacao.blank?
        erros.add(:base, 'Descreva na observação o que precisa ser consultado')
      end
    end
  end
end
