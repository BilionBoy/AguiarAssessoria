# frozen_string_literal: true

module Simpli
  # Dados fictícios para o Mac e a homologação: equipe do dossiê e um pedido em cada estado possível.
  class Demo
    SENHA = 'Next@2026'

    def call
      raise 'simpli:demo não roda em produção' if Rails.env.production? && !Simpli.homologacao?

      ActiveRecord::Base.transaction do
        limpar
        @empresa = EEmpresa.first
        @admin = User.joins(:g_tipo_usuario).find_by(g_tipo_usuarios: { codigo: 'admin' })
        @admin.update!(e_empresa: @empresa) if @admin.e_empresa.nil?
        equipe
        pedidos
        contratos_por_status
        financeiro
        crm
        operacao_fase2
      end
      puts "Demo pronta: #{ESolicitacao.count} pedidos, #{EContrato.count} contratos, senha #{SENHA}"
    end

    private

    def limpar
      ELoteItem.delete_all
      ESolicitacao.update_all(e_lote_id: nil)
      ELote.delete_all
      EPendenciaBancaria.find_each { |p| p.anexos.purge }
      EPendenciaBancaria.delete_all
      EModoEspecial.delete_all
      ERetorno.delete_all
      EFechamentoItem.delete_all
      EFechamento.find_each { |f| f.comprovante.purge }
      EFechamento.delete_all
      EMovimentoCorretor.delete_all
      EHistorico.delete_all
      EPendencia.find_each { |p| p.anexos.purge }
      EPendencia.delete_all
      EOperacao.update_all(e_contrato_id: nil)
      EContrato.where.not(digitador_id: nil).find_each(&:destroy)
      EOperacao.delete_all
      EOferta.delete_all
      ESolicitacaoVinculo.delete_all
      ActiveRecord::Base.connection.execute('DELETE FROM e_solicitacoes_g_bancos')
      ESolicitacao.update_all(origem_id: nil)
      ESolicitacao.find_each { |s| s.contracheque.purge }
      ESolicitacao.delete_all
    end

    def usuario(email, nome, cpf, **funcoes)
      tipo = GTipoUsuario.find_by!(codigo: 'usuario')
      ativo = GStatusUser.find_by!(codigo: 'ativo')
      u = User.find_or_initialize_by(email: email)
      u.assign_attributes(nome_completo: nome, cpf: cpf, telefone: '(69) 99999-0000', g_tipo_usuario: tipo,
                          g_status_user: ativo, e_empresa: @empresa, password: SENHA, must_change_password: false,
                          opera: false, vende: true, **funcoes)
      u.save!
      u
    end

    def equipe
      @gerente = usuario('gerente@demo.simpli', 'Gerente Demo', cpf(6), g_tipo_usuario: GTipoUsuario.find_by!(codigo: 'gerente'))
      @irma = usuario('irma@demo.simpli', 'Ana Paula Aguiar', cpf(1), opera: true)
      @carlos = usuario('carlos@demo.simpli', 'Carlos Henrique Souza', cpf(2))
      @juliana = usuario('juliana@demo.simpli', 'Juliana Martins Rocha', cpf(3))
      @marcos = usuario('marcos@demo.simpli', 'Marcos Vinícius Lima', cpf(4))
      @patricia = usuario('patricia@demo.simpli', 'Patrícia Gomes Freitas', cpf(5))
    end

    def pedidos
      gov = orgao('gov_ro'); pvh = orgao('pref_pvh'); inss = orgao('inss'); fgts = orgao('antecipacao_fgts')
      ct = orgao('credito_trabalhador'); federal = orgao('federal')

      p1 = abrir(@carlos, 'MARIA DAS GRAÇAS FICTÍCIA', gov, presencial: true, minutos: 4,
                 vinculos: [{ identificador: '300100200', margem_disponivel: '412,30' }])
      abrir(@juliana, 'JOÃO BATISTA EXEMPLO', inss, minutos: 22, observacao: 'Cliente quer saber do refin.',
            vinculos: [{ identificador: '1234567890', especie: '41 - Aposentadoria por idade', margem_disponivel: '180,00', margem_cartao: '0,00' },
                       { identificador: '9876543210', especie: '21 - Pensão por morte', margem_disponivel: '-35,50' }])
      abrir(@marcos, 'ROSÂNGELA DEMONSTRAÇÃO', fgts, minutos: 38, telefone: '(69) 98111-2233', nascimento: '1985-03-14',
            bancos: %w[Facta\ Financeira Pan C6\ Bank])
      abrir(@patricia, 'WELLINGTON TESTE SILVA', ct, minutos: 51, telefone: '(69) 99222-3344')

      p5 = abrir(@juliana, 'FRANCISCA PEREIRA MODELO', pvh, minutos: 70, vinculos: [{ identificador: '55443', margem_disponivel: '250,00' }])
      Solicitacoes::Assumir.call(p5, @irma)

      p6 = abrir(@carlos, 'ANTÔNIO CARLOS EXEMPLAR', gov, minutos: 95, vinculos: [{ identificador: '300555111' }])
      Solicitacoes::Assumir.call(p6, @admin)
      Pendencias::Abrir.call(solicitacao: p6, usuario: @admin, motivo: 'documento', detalhe: 'O contracheque veio cortado; enviar a foto inteira.')

      @p7 = p7 = abrir(@marcos, 'LUCIANA FICTÍCIA ARAÚJO', gov, minutos: 180, vinculos: [{ identificador: '300777888', margem_disponivel: '520,00', margem_cartao: '95,00' }])
      Solicitacoes::Assumir.call(p7, @irma)
      Solicitacoes::Responder.call(p7, @irma, resposta: 'Margem livre no Gov. RO. Seguem duas opções.', ofertas: [
        { g_banco_id: banco('Daycoval'), g_tipo_operacao_id: operacao('novo'), prazo: 96, valor_parcela: '280,00', valor_liberado: '8.500,00', produto: 'Tabela Gov RO 96x' },
        { g_banco_id: banco('Pan'), g_tipo_operacao_id: operacao('cartao_consignado'), prazo: 84, valor_parcela: '95,00', valor_liberado: '2.900,00' }
      ])

      @p8 = p8 = abrir(@patricia, 'RAIMUNDO NONATO DEMO', federal, minutos: 300, vinculos: [{ identificador: '1122334', margem_disponivel: '610,00' }])
      Solicitacoes::Assumir.call(p8, @admin)
      Solicitacoes::Responder.call(p8, @admin, resposta: 'Duas operações possíveis.', ofertas: [
        { g_banco_id: banco('Banco do Brasil'), g_tipo_operacao_id: operacao('refinanciamento'), prazo: 96, valor_parcela: '310,00', valor_liberado: '9.200,00' },
        { g_banco_id: banco('Bradesco'), g_tipo_operacao_id: operacao('novo'), prazo: 84, valor_parcela: '260,00', valor_liberado: '7.000,00' }
      ])
      d1 = digitacao_da_oferta(p8, @patricia, minutos: 240)
      Solicitacoes::Assumir.call(d1, @admin)
      Operacoes::Digitar.call(operacao: d1.operacoes.first, usuario: @admin,
                              dados: { numero_contrato: 'BB-2026-55871', data_digitacao: Date.current })

      p9 = abrir(@carlos, 'TEREZINHA SIMULADA COSTA', pvh, minutos: 60 * 24 * 9, vinculos: [{ identificador: '66778', margem_disponivel: '330,00' }])
      Solicitacoes::Assumir.call(p9, @irma)
      Solicitacoes::Responder.call(p9, @irma, resposta: 'Aprovado na Facta.', ofertas: [
        { g_banco_id: banco('Facta Financeira'), g_tipo_operacao_id: operacao('novo'), prazo: 72, valor_parcela: '210,00', valor_liberado: '6.100,00' }
      ])
      d2 = digitacao_da_oferta(p9, @carlos, minutos: 60 * 24 * 8)
      Solicitacoes::Assumir.call(d2, @irma)
      r = Operacoes::Digitar.call(operacao: d2.operacoes.first, usuario: @irma,
                                  dados: { numero_contrato: 'FACTA-778120', data_digitacao: 8.days.ago.to_date })
      r.registro.update_columns(status_atualizado_em: 8.days.ago, g_status_contrato_id: GStatusContrato.find_by!(codigo: 'aguardando_assinatura').id)

      d3 = abrir(@juliana, 'GERALDO EXEMPLO NUNES', gov, tipo: 'digitacao', minutos: 15, operacoes: [
        { g_tipo_operacao_id: operacao('portabilidade'), g_banco_id: banco('Santander'), prazo: 96, valor_parcela: '199,90', valor_liberado: '5.400,00' },
        { g_tipo_operacao_id: operacao('cartao_beneficio'), g_banco_id: banco('BMG'), prazo: 84, valor_parcela: '60,00', valor_liberado: '1.800,00' }
      ])
      _ = d3

      @p11 = p11 = abrir(@marcos, 'SEBASTIÃO CANCELADO DEMO', gov, minutos: 400, vinculos: [{ identificador: '300999000' }])
      Solicitacoes::Cancelar.call(p11, @marcos, 'Cliente desistiu antes da consulta')

      p12 = abrir(@patricia, 'IRACEMA CORRIGIDA TESTE', inss, minutos: 130,
                  vinculos: [{ identificador: '5544332211', especie: '32 - Aposentadoria por invalidez' }])
      Solicitacoes::Assumir.call(p12, @irma)
      pend = Pendencias::Abrir.call(solicitacao: p12, usuario: @irma, motivo: 'cadastro', detalhe: 'Confirmar a espécie no extrato.').registro
      Pendencias::Responder.call(pendencia: pend, usuario: @patricia, retorno: 'Espécie confirmada no extrato: 32.')
      _ = p1
    end

    def abrir(vendedor, nome, orgao, minutos:, tipo: 'simulacao', presencial: false, vinculos: [], operacoes: [],
              telefone: nil, nascimento: nil, bancos: [], observacao: nil, origem: nil)
      cpf_cliente = cpf(100 + ESolicitacao.count + rand(1000))
      atributos = { tipo: tipo, g_orgao_id: orgao.id, presencial: presencial, telefone_consulta: telefone,
                    observacao: observacao, origem_id: origem&.id,
                    g_banco_ids: bancos.map { |b| banco(b) },
                    vinculos_attributes: vinculos.each_with_index.to_h { |v, i| [i.to_s, v] },
                    operacoes_attributes: operacoes.each_with_index.to_h { |o, i| [i.to_s, o] } }
      r = Solicitacoes::Abrir.call(usuario: vendedor, cpf: origem ? origem.e_cliente.cpf : cpf_cliente, nome: nome,
                                   data_nascimento: nascimento, atributos: atributos)
      raise "Demo: #{nome}: #{r.erro}" unless r.ok?

      quando = minutos.minutes.ago
      r.registro.update_columns(created_at: quando, entrou_na_fila_em: quando)
      r.registro.historicos.update_all(created_at: quando)
      r.registro
    end

    def digitacao_da_oferta(origem, vendedor, minutos:)
      oferta = origem.ofertas.first
      abrir(vendedor, origem.e_cliente.nome_completo, origem.g_orgao, tipo: 'digitacao', minutos: minutos, origem: origem,
                                                                      operacoes: [{ e_oferta_id: oferta.id, g_tipo_operacao_id: oferta.g_tipo_operacao_id, g_banco_id: oferta.g_banco_id,
                                                                                    prazo: oferta.prazo, valor_parcela: oferta.valor_parcela.to_s, valor_liberado: oferta.valor_liberado.to_s }])
    end

    # Um contrato avulso por status, para testar acompanhamento, Pago e totais (DEMO-<status>).
    def contratos_por_status
      clientes = ECliente.where(e_empresa_id: @empresa.id).order(:id).to_a
      corretores = [@carlos, @juliana, @marcos, @patricia, @irma]
      bancos = GBanco.order(:nome_fantasia).limit(5).pluck(:id)
      GStatusContrato.na_ordem.where.not(codigo: nil).each_with_index do |st, i|
        c = EContrato.find_or_initialize_by(numero_contrato: "DEMO-#{st.codigo.upcase}")
        c.assign_attributes(e_empresa_id: @empresa.id, e_cliente: clientes[i % clientes.size], user: corretores[i % corretores.size],
                            g_orgao: orgao('gov_ro'), g_banco_id: bancos[i % bancos.size], g_tipo_operacao_id: operacao('novo'),
                            g_status_contrato: st, quantidade_parcelas: 84, valor_parcela: 100 + (i * 25), valor_total: 4000 + (i * 900),
                            data_cadastro: Date.current - (20 - i), data_pagamento: (Date.current - 2 if st.pago?))
        c.save!
      end
    end

    # Comissões em todos os estados: aguardando, recebida, zero, sem repasse, em rascunho e paga, mais estorno e adiantamento.
    def financeiro
      Promotoras::Atualizar.call
      prom = GPromotora.na_ordem.to_a
      @patricia.update!(recebe_comissao_propria: false)
      recebida = Date.current - 3
      aguarda = comissao('AGUARDA', @carlos, prom[0], nil, 44, nil)
      comissao('CARLOS-1', @carlos, prom[0], 900, 44, recebida)
      comissao('CARLOS-2', @carlos, prom[1], 640, 50, recebida)
      comissao('ZERO', @carlos, prom[2], 0, 44, recebida)
      comissao('SEM-REPASSE', @patricia, prom[1], 520, nil, recebida)
      j1 = comissao('JULIANA-1', @juliana, prom[0], 1200, 45, recebida - 20)
      m1 = comissao('MARCOS-1', @marcos, prom[2], 700, 40, recebida)
      raise 'demo: comissão aguardando virou elegível' if EContrato.elegiveis_para_fechamento.exists?(aguarda.id)

      pago = ok!(Fechamentos::Montar.call(usuario: @gerente, corretor: @juliana, contrato_ids: [j1.id], movimentos: {}))
      ok!(Fechamentos::ConfirmarPagamento.call(fechamento: pago, usuario: @gerente, pago_em: Date.current - 10))
      ok!(Movimentos::Lancar.call(usuario: @gerente, dados: { user_id: @juliana.id, tipo: 'estorno', e_contrato_id: j1.id, valor: '135,00', data: Date.current - 1, observacao: 'Contrato cancelado pelo banco após o pagamento' }))
      ok!(Movimentos::Lancar.call(usuario: @gerente, dados: { user_id: @carlos.id, tipo: 'adiantamento', valor: '200,00', data: Date.current - 5, observacao: 'Adiantamento pedido pelo corretor' }))
      ok!(Movimentos::Lancar.call(usuario: @gerente, dados: { user_id: @marcos.id, tipo: 'adiantamento', valor: '80,00', data: Date.current - 4 }))
      ok!(Fechamentos::Montar.call(usuario: @gerente, corretor: @marcos, contrato_ids: [m1.id], movimentos: {}, observacao: 'Conferir antes de pagar'))
    end

    # Retornos em todos os estados e simulações paradas com cada classificação (respostas 8 a 10).
    def crm
      gov = orgao('gov_ro'); pvh = orgao('pref_pvh'); inss = orgao('inss')
      antigas = [
        [@juliana, 'ODETE REATIVAR EXEMPLO', pvh, 35, '77881', 'oferecer_depois', 'Margem baixa agora; refazer quando aumentar.'],
        [@carlos, 'JOAQUIM PARADO FICTÍCIO', gov, 62, '300123456', 'sem_retorno', 'Margem livre de R$ 410,00.'],
        [@patricia, 'BENEDITA JÁ FECHOU DEMO', inss, 20, '1234567890', 'fechou_negocio', 'Duas opções enviadas.']
      ].map do |vend, nome, org, dias, ident, cls, resposta|
        s = abrir(vend, nome, org, minutos: dias * 24 * 60, vinculos: [{ identificador: ident, especie: (org == inss ? '41' : nil), margem_disponivel: '410,00' }.compact])
        Solicitacoes::Assumir.call(s, @irma)
        ok!(Solicitacoes::Responder.call(s, @irma, resposta: resposta, ofertas: []))
        ok!(Solicitacoes::Classificar.call(usuario: vend, solicitacao: s, classificacao: cls))
        s
      end
      ok!(Solicitacoes::Classificar.call(usuario: @marcos, solicitacao: @p7, classificacao: 'aguardando_cliente', contato: 'Cliente vai conversar com a esposa e responde na semana.'))
      ok!(Solicitacoes::Classificar.call(usuario: @marcos, solicitacao: @p11, classificacao: 'sem_interesse', contato: 'Disse que não quer mais empréstimo.'))
      atrasado = ok!(Retornos::Agendar.call(usuario: @marcos, solicitacao: @p7, agendado_para: 1.hour.from_now, assunto: 'Ligar para saber se a esposa topou'))
      atrasado.update_columns(agendado_para: Date.yesterday.in_time_zone.change(hour: 10))
      ok!(Retornos::Agendar.call(usuario: @marcos, solicitacao: @p7, agendado_para: 2.hours.from_now, assunto: 'Mandar a simulação atualizada no WhatsApp'))
      ok!(Retornos::Agendar.call(usuario: @juliana, solicitacao: antigas[0], agendado_para: (Date.current + 3).in_time_zone.change(hour: 9), assunto: 'Ver se a margem aumentou'))
      feito = ok!(Retornos::Agendar.call(usuario: @carlos, solicitacao: antigas[1], agendado_para: 1.hour.from_now, assunto: 'Primeira tentativa de contato'))
      ok!(Retornos::Atualizar.call(usuario: @carlos, retorno: feito, acao: 'concluir', resultado: 'Não atendeu; caixa postal'))
      cancelado = ok!(Retornos::Agendar.call(usuario: @patricia, solicitacao: antigas[2], agendado_para: 1.day.from_now, assunto: 'Confirmar documentos'))
      ok!(Retornos::Atualizar.call(usuario: @patricia, retorno: cancelado, acao: 'cancelar'))
      metas = { @carlos.id => '40.000,00', @juliana.id => '20.000,00', @marcos.id => '25.000,00', @irma.id => '10.000,00', 'empresa' => '150.000,00' }
      ok!(Metas::Definir.call(usuario: @gerente, mes: Date.current, valores: metas))
    end

    # Lote em cada passo, pendência do banco em cada situação, modo especial ligado e pensionista no Federal (respostas 12 a 15).
    def operacao_fase2
      @p8.vinculos.first&.update!(pensionista: true, instituidor: 'JOSÉ NONATO DEMO (matr. 7788)')
      aberto = ESolicitacao.abertas.where(g_orgao: orgao('gov_ro')).first
      texto = ["#{cpf(501)}; ROSA LOTE EXEMPLO; 300501501", "#{cpf(502)}; PEDRO LOTE FICTÍCIO; 300502502",
               "#{cpf(503)}; SEM MATRÍCULA DEMO", '123.456.789-00', aberto&.e_cliente&.cpf].compact.join("\n")
      lote = ok!(Lotes::Montar.call(usuario: @carlos, g_orgao_id: orgao('gov_ro').id, texto: texto, observacao: 'Campanha de aumento de margem'))
      ok!(Lotes::Enviar.call(usuario: @carlos, lote: lote))
      ok!(Lotes::Montar.call(usuario: @juliana, g_orgao_id: orgao('pref_pvh').id, texto: "#{cpf(504)}; LÚCIA CONFERIR DEMO; 77001\n#{cpf(505)}; ÍTALO CONFERIR DEMO; 77002"))

      contratos = EContrato.where('numero_contrato LIKE ?', 'DEMO-%').where.not(user_id: nil).order(:id).to_a
      ok!(PendenciasBancarias::Abrir.call(usuario: @irma, contrato: contratos[0], dados: { motivo: 'biometria', lado: 'cliente', detalhe: 'Banco pediu nova selfie com documento na mão.' }))
      b = ok!(PendenciasBancarias::Abrir.call(usuario: @gerente, contrato: contratos[1], dados: { motivo: 'margem', lado: 'banco', responsavel_id: @irma.id, detalhe: 'Averbação recusada: conferir margem no portal.' }))
      ok!(PendenciasBancarias::Atualizar.responder(usuario: @irma, pendencia: b, resposta: 'Margem liberada no portal; reenviado ao banco.'))
      c = ok!(PendenciasBancarias::Abrir.call(usuario: @irma, contrato: contratos[2], dados: { motivo: 'conta', lado: 'cliente', detalhe: 'Conta informada é poupança; banco pede conta corrente.' }))
      ok!(PendenciasBancarias::Atualizar.responder(usuario: c.responsavel, pendencia: c, resposta: 'Cliente mandou a conta corrente.'))
      ok!(PendenciasBancarias::Atualizar.resolver(usuario: @irma, pendencia: c))

      EExpediente.da_empresa(@empresa.id).update!(hora_inicio: '08:00', hora_fim: '19:00', sabado: false, domingo: false)
      antigo = ok!(Expediente::Configurar.ativar_especial(usuario: @gerente, dados: { motivo: 'Aumento de margem INSS', inicio: (Date.current - 40).iso8601, fim: (Date.current - 30).iso8601, hora_inicio: '07:00', hora_fim: '21:00', sabado: '1', g_orgao_ids: [orgao('inss').id] }))
      antigo.update!(encerrado_em: antigo.fim_em - 2.days, encerrado_por: @gerente)
      ok!(Expediente::Configurar.ativar_especial(usuario: @gerente, dados: { motivo: 'Aumento de margem Gov. RO', inicio: Date.current.iso8601, fim: (Date.current + 5).iso8601, hora_inicio: '07:00', hora_fim: '22:00', sabado: '1', g_orgao_ids: [orgao('gov_ro').id] }))
    end

    def ok!(resultado) = resultado.ok? ? resultado.registro : raise("demo: #{resultado.erro}")

    def comissao(sufixo, corretor, promotora, valor, pct, recebida_em)
      cli = ECliente.where(e_empresa_id: @empresa.id).order(:id).to_a
      c = EContrato.find_or_initialize_by(numero_contrato: "DEMO-COM-#{sufixo}")
      c.assign_attributes(e_empresa_id: @empresa.id, e_cliente: cli[sufixo.sum % cli.size], user: corretor, g_orgao: orgao('gov_ro'),
                          g_banco_id: GBanco.order(:nome_fantasia).first.id, g_tipo_operacao_id: operacao('novo'),
                          g_status_contrato: GStatusContrato.find_by!(codigo: 'pago'), quantidade_parcelas: 84, valor_parcela: 180,
                          valor_total: (valor.to_i * 12) + 3000, data_cadastro: Date.current - 15, data_pagamento: Date.current - 8,
                          g_promotora: promotora, valor_comissao: valor, percentual_repasse: pct, comissao_recebida_em: recebida_em)
      c.save!
      c
    end

    def orgao(codigo) = GOrgao.find_by!(codigo: codigo)
    def operacao(codigo) = GTipoOperacao.find_by!(codigo: codigo).id
    def banco(nome) = GBanco.find_by!(nome_fantasia: nome).id

    # CPF fictício com dígitos válidos, gerado a partir de um número.
    def cpf(semente)
      base = format('%09d', 900_000_000 + semente * 7919 % 99_999_999).chars.map(&:to_i).first(9)
      [9, 10].each do |n|
        soma = base.first(n).each_with_index.sum { |x, i| x * (n + 1 - i) }
        base << ((soma * 10) % 11) % 10
      end
      base.join
    end
  end
end
