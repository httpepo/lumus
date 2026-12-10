import LumusCore
import SwiftUI

struct MotionPanel: View {
    @Binding var motion: Motion

    var body: some View {
        Grid(
            alignment: .leading,
            horizontalSpacing: FieldMetrics.columnSpacing,
            verticalSpacing: FieldMetrics.rowSpacing,
        ) {
            GridRow {
                PickerField(title: "Estilo", selection: builtInStyle, label: \.title)
                    .gridCellColumns(2)
            }
            GridRow {
                PickerField(title: "Velocidade", selection: $motion.speed, label: \.title)
                SliderField(title: "Intensidade", value: $motion.intensity, range: Motion.intensityRange)
            }
            GridRow {
                SliderField(title: "Brilho", value: $motion.glow, range: Motion.unitRange)
                SliderField(title: "Granulação", value: $motion.grain, range: Motion.unitRange)
            }
        }
    }

    private var builtInStyle: Binding<MotionStyle> {
        Binding(
            get: { motion.animation.builtInStyle ?? .liquid },
            set: { motion.animation = .builtIn($0) },
        )
    }
}

private extension LumusCore.Animation {
    var builtInStyle: MotionStyle? {
        guard case let .builtIn(style) = self else { return nil }
        return style
    }
}
