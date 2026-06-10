import SwiftUI

struct SplashView: View {
    var onFinish: () -> Void
    @State private var progress: Double = 0.0

    var body: some View {
        ZStack {
            Image("加载页")
                .resizable()
                .ignoresSafeArea()

            VStack {
                Spacer()

                VStack(spacing: 16) {
                    Text("梦想实现中……")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.5), radius: 2, x: 1, y: 1)

                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 11)
                            .fill(Color.white)
                            .frame(height: 22)
                            .shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4)

                        RoundedRectangle(cornerRadius: 11)
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [Color.cyan.opacity(0.3), Color.green.opacity(0.3)]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: UIScreen.main.bounds.width * 0.7 * progress, height: 22)
                            .shadow(color: Color.cyan.opacity(0.6), radius: 8, x: 0, y: 0)
                            .shadow(color: Color.green.opacity(0.4), radius: 4, x: 0, y: 0)
                            .animation(.easeInOut(duration: 0.3), value: progress)
                    }
                    .frame(width: UIScreen.main.bounds.width * 0.7)
                }
                .padding(.bottom, 20)
            }
        }
        .onAppear {
            startProgressAnimation()
        }
    }

    private func startProgressAnimation() {
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { timer in
            withAnimation(.easeInOut(duration: 0.1)) {
                progress += 0.05
                if progress >= 1.0 {
                    progress = 1.0
                    timer.invalidate()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        onFinish()
                    }
                }
            }
        }
    }
}

#Preview {
    SplashView(onFinish: {})
}
