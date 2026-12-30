# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Fase 2, respostas 12 a 15: lote de CPFs, campos por convênio, pendência do banco e expediente.
class Fase2OperacaoTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  def cpf_aleatorio
    base = Array.new(9) { rand(10) }
    2.times { base << (((base.each_with_index.sum { |d, i| d * (base.size + 1 - i) } * 10) % 11) % 10) }
    base.join
  end

  def pessoa(nome, tipo_codigo: 'usuario', **extra)
    User.create!({ email: "#{nome.parameterize}#{SecureRandom.hex(2)}@teste.com", password: 'Senha@12345', nome_completo: nome,
                   cpf: cpf_aleatorio, telefone: '(69) 98888-0000', e_empresa: empresa, must_change_password: false, vende: true,
                   g_tipo_usuario: GTipoUsuario.find_or_create_by!(codigo: tipo_codigo) { |t| t.descricao = tipo_codigo.upcase },
                   g_status_user: GStatusUser.find_or_create_by!(codigo: 'ativo') { |s| s.descricao = 'Ativo' } }.merge(extra))
  end

  def carlos = @carlos ||= pessoa('Carlos Lote')
  def juliana = @juliana ||= pessoa('Juliana Lote')
  def operador = @operador ||= pessoa('Ana Banco', opera: true)
  def gerente = @gerente ||= pessoa('Gerente Op', tipo_codigo: 'gerente')

  def abrir(orgao_codigo, vinculo = {}, **extra)
    Solicitacoes::Abrir.call(usuario: carlos, cpf: cpf_aleatorio, nome: 'CLIENTE CONVENIO',
                             atributos: { tipo: 'simulacao', g_orgao_id: orgao(orgao_codigo).id, vinculos_attributes: { '0' => vinculo } }.merge(extra))
  end

  test 'resposta 13: IPAM pede matrícula, Federal pede instituidor do pensionista, Outros é livre' do
    assert_match 'Informe Matrícula', abrir('ipam_pvh').erro.to_s
    assert abrir('ipam_pvh', { identificador: '5544' }).ok?
    assert_match 'Matrícula / SIAPE', abrir('federal').erro.to_s
    assert_match 'instituidor', abrir('federal', { identificador: '1122', pensionista: '1' }).erro.to_s
    assert abrir('federal', { identificador: '1122', pensionista: '1', instituidor: 'JOSÉ' }).ok?
    assert abrir('outros').ok?, 'Outros: matrícula e observação opcionais'
  end

  test 'resposta 12: lote confere linha a linha, sem duplicar pedido aberto' do
    gov = orgao('gov_ro')
    aberto = abrir('gov_ro', { identificador: '300' }).registro
    novo1 = cpf_aleatorio
    novo2 = cpf_aleatorio
    texto = "#{novo1}; ANA LOTE; 3001\n#{novo1}; REPETIDA\n#{novo2}; SEM MATRICULA\n123\n#{aberto.e_cliente.cpf}\n"
    sign_in carlos
    post lotes_path, params: { g_orgao_id: gov.id, texto: texto, observacao: 'Campanha' }
    lote = ELote.last
    assert_redirected_to lote_path(lote)
    st = lote.itens.to_h { |i| [i.cpf, i.status] }
    assert_equal 4, st.size, 'CPF repetido na lista entra uma vez'
    assert_equal 'pronto', st[novo1]
    assert_equal 'falta_dado', st[novo2]
    assert_equal 'invalido', st['123']
    assert_equal 'ja_aberto', st[aberto.e_cliente.cpf]

    post enviar_lote_path(lote)
    assert_equal 1, ESolicitacao.where(e_lote_id: lote.id).count
    s = ESolicitacao.find_by(e_lote_id: lote.id)
    assert_equal 'Campanha', s.observacao
    assert_equal carlos, s.vendedor
    post enviar_lote_path(lote)
    assert_equal 1, ESolicitacao.where(e_lote_id: lote.id).count, 'reenviar não duplica'

    item = lote.itens.find_by(cpf: novo2)
    patch lote_item_path(lote, item), params: { nome: 'SEM MATRICULA', identificador: '3009' }
    assert_equal 'pronto', item.reload.status
    post enviar_lote_path(lote)
    assert_equal 2, ESolicitacao.where(e_lote_id: lote.id).count
    get lote_path(lote)
    assert_includes response.body, 'na fila'

    sign_in juliana
    get lote_path(lote)
    assert_response :redirect, 'lote de outro corretor não abre'
  end

  test 'resposta 12: convênio que pede telefone fica fora do lote' do
    fgts = orgao('antecipacao_fgts')
    r = Lotes::Montar.call(usuario: carlos, g_orgao_id: fgts.id, texto: cpf_aleatorio)
    assert_not r.ok?
    assert_match 'pedido individual', r.erro
  end

  test 'resposta 14: pendência do banco vai ao corretor, ele responde, a operação resolve' do
    k = EContrato.create!(contrato_attrs(cliente).merge(e_empresa_id: empresa.id, user: carlos))
    sign_in carlos
    post e_contrato_pendencias_bancarias_path(k), params: { motivo: 'biometria', lado: 'cliente', detalhe: 'Nova selfie' }
    assert_empty k.pendencias_bancarias.reload, 'corretor não abre pendência'

    sign_in operador
    post e_contrato_pendencias_bancarias_path(k), params: { motivo: 'biometria', lado: 'cliente', detalhe: '' }
    assert_empty k.pendencias_bancarias.reload, 'detalhe é obrigatório'
    post e_contrato_pendencias_bancarias_path(k), params: { motivo: 'biometria', lado: 'cliente', detalhe: 'Nova selfie com documento' }
    p = k.pendencias_bancarias.reload.first
    assert_equal carlos, p.responsavel

    sign_in juliana
    get pendencias_bancarias_path
    assert_not_includes response.body, 'Nova selfie com documento'

    sign_in carlos
    get e_solicitacoes_path
    assert_includes response.body, '1 pendência do banco esperando você'
    get avisos_e_solicitacoes_path(inicio: 1)
    assert_equal 1, response.parsed_body['contadores']['banco']
    patch responder_pendencia_bancaria_path(p), params: { resposta: 'Cliente mandou a selfie' }
    assert_equal 'respondida', p.reload.status
    patch resolver_pendencia_bancaria_path(p)
    assert_equal 'respondida', p.reload.status, 'corretor não dá por resolvida'

    sign_in operador
    patch resolver_pendencia_bancaria_path(p)
    assert_equal 'resolvida', p.reload.status
    textos = k.historicos.reload.map(&:descricao).join(' | ')
    assert_match 'Pendência do banco: Selfie ou biometria', textos
    assert_match 'respondida: Cliente mandou a selfie', textos
    assert_match 'resolvida', textos
  end

  test 'resposta 15: horário normal, modo especial por convênio e volta sozinho' do
    seg10 = Time.zone.parse('2027-01-04 10:00')
    seg20 = Time.zone.parse('2027-01-04 20:30')
    sab10 = Time.zone.parse('2027-01-09 10:00')
    assert Expediente::Vigente.aberto?(empresa_id: empresa.id, agora: seg10)
    assert_not Expediente::Vigente.aberto?(empresa_id: empresa.id, agora: seg20)
    assert_not Expediente::Vigente.aberto?(empresa_id: empresa.id, agora: sab10)

    sign_in gerente
    patch expediente_path, params: { hora_inicio: '09:00', hora_fim: '08:00' }
    assert_equal '08:00', EExpediente.da_empresa(empresa.id).hora_inicio, 'fim antes do início não salva'
    post especial_expediente_path, params: { motivo: 'Aumento de margem', inicio: '2027-01-01', fim: '2027-01-10', hora_inicio: '07:00', hora_fim: '22:00', sabado: '1', g_orgao_ids: [orgao('gov_ro').id] }
    modo = EModoEspecial.last
    assert Expediente::Vigente.aberto?(empresa_id: empresa.id, g_orgao_id: orgao('gov_ro').id, agora: seg20)
    assert Expediente::Vigente.aberto?(empresa_id: empresa.id, g_orgao_id: orgao('gov_ro').id, agora: sab10)
    assert_not Expediente::Vigente.aberto?(empresa_id: empresa.id, g_orgao_id: orgao('inss').id, agora: seg20), 'só o convênio escolhido'
    assert_not Expediente::Vigente.aberto?(empresa_id: empresa.id, g_orgao_id: orgao('gov_ro').id, agora: Time.zone.parse('2027-01-11 20:30')), 'acabou a validade'
    patch encerrar_expediente_path(modo_id: modo.id)
    assert_not Expediente::Vigente.aberto?(empresa_id: empresa.id, g_orgao_id: orgao('gov_ro').id, agora: seg20)
    get expediente_path
    assert_response :success

    sign_in carlos
    get expediente_path
    assert_response :redirect
  end
end
