import SwiftUI

struct ShaderReference: View {
    private struct Entry: Identifiable {
        let symbol: String
        let meaning: String

        var id: String {
            symbol
        }
    }

    private enum Metrics {
        static let codeSize = 12.0
        static let entrySpacing = 2.0
    }

    private static let signature = Entry(
        symbol: "float3 animation(LumusInput in)",
        meaning: String(localized: "Escreva esta função. Ela devolve a cor do pixel, RGB de 0 a 1."),
    )

    private static let inputs = [
        Entry(symbol: "in.uv", meaning: String(localized: "Posição de 0 a 1 a partir do canto superior esquerdo.")),
        Entry(symbol: "in.p", meaning: String(localized: "Posição centrada, com altura 1 e y para cima.")),
        Entry(symbol: "in.pixel", meaning: String(localized: "Coordenada do pixel.")),
        Entry(symbol: "in.resolution", meaning: String(localized: "Tamanho do quadro em pixels.")),
        Entry(symbol: "in.aspect", meaning: String(localized: "Largura dividida pela altura.")),
        Entry(
            symbol: "in.phase",
            meaning: String(localized: "Ângulo do loop. sin(in.phase) e cos(in.phase) fecham o loop de 30 s."),
        ),
        Entry(
            symbol: "in.progress",
            meaning: String(localized: "De 0 a 1 ao longo do loop. Use dentro de funções periódicas."),
        ),
        Entry(symbol: "in.cycles", meaning: String(localized: "Voltas por loop, a velocidade escolhida.")),
        Entry(symbol: "in.intensity", meaning: String(localized: "Intensidade, de 0 a 1,6.")),
        Entry(symbol: "in.glow", meaning: String(localized: "Brilho, de 0 a 1.")),
        Entry(
            symbol: "in.colors[i], in.colorCount",
            meaning: String(localized: "As cores da paleta, da primeira à última."),
        ),
    ]

    private static let helpers = [
        Entry(symbol: "lumusPalette(in, t)", meaning: String(localized: "O degradê da paleta, com t de 0 a 1.")),
        Entry(symbol: "lumusColor(in, i)", meaning: String(localized: "A cor i da paleta.")),
        Entry(
            symbol: "lumusHash(p)",
            meaning: String(localized: "Um número pseudoaleatório de 0 a 1 para cada ponto."),
        ),
        Entry(symbol: "lumusNoise(p)", meaning: String(localized: "Ruído suave de 0 a 1.")),
        Entry(symbol: "lumusFbm(p)", meaning: String(localized: "Ruído fractal de 0 a 1, com mais detalhe.")),
        Entry(
            symbol: String(localized: "lumusOrbit(in, raio)"),
            meaning: String(localized: "Um ponto que dá uma volta por ciclo. Ruído amostrado nele fecha o loop."),
        ),
        Entry(
            symbol: String(localized: "lumusRotation(ângulo)"),
            meaning: String(localized: "Matriz que gira um float2 pelo ângulo."),
        ),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: LumusSpacing.medium) {
                section("Sua função", entries: [Self.signature])
                section("Entrada: LumusInput in", entries: Self.inputs)
                section("Funções do Lumus", entries: Self.helpers)
            }
            .padding(LumusSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .textSelection(.enabled)
    }

    private func section(_ title: LocalizedStringKey, entries: [Entry]) -> some View {
        VStack(alignment: .leading, spacing: LumusSpacing.small) {
            Text(title)
                .lumusTextStyle(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(LumusColor.ink900)
                .accessibilityAddTraits(.isHeader)
            ForEach(entries) { entry in
                VStack(alignment: .leading, spacing: Metrics.entrySpacing) {
                    Text(entry.symbol)
                        .font(.system(size: Metrics.codeSize, design: .monospaced))
                        .foregroundStyle(LumusColor.ink900)
                    Text(entry.meaning)
                        .lumusTextStyle(.caption)
                        .foregroundStyle(LumusColor.ink600)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
