# 0.10.5 — Save Integrity & Transactional Persistence

- Personagem, mundo e regiões compartilham uma decisão de gravação. Corrigidos o piso grátis, o piso pago perdido e a coleta duplicada após interrupção.
- Custos, reembolsos, crafting, bancadas, mineração e viagens propagam erros de gravação. A recuperação usa índices por mundo e cópias verificadas.
- JSON incompleto, regiões incompatíveis e versões futuras recebem tratamento explícito. O HUD também informa recuperações durante a exploração.
- Mantidos os formatos de personagem v2, mundo v4 e região v1. Copie a pasta inteira antes de atualizar, inclusive a nova pasta `generations` após a primeira abertura. Não alterne versões que escrevem na mesma pasta.
- Sem mudanças em artes, natação ou descarregamento de construções e regiões.

**Estado para revisão.** A bateria nova passou no Linux. A suíte histórica mantém dez falhas de expectativas anteriores. O Android ainda não foi validado.

[Relatório](docs/0105_RELATORIO.md) · [Auditoria](docs/0105_ARQUITETURA.md) · [Armazenamento](docs/0105_ARMAZENAMENTO.md) · [Testes](docs/0105_TESTES.md) · [Medições](docs/0105_MEDICOES.md) · [Evidências](docs/0105_EVIDENCIAS.md)
