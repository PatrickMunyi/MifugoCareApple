import SwiftUI
import AuthenticationServices

class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var userIdentifier: String?
    @Published var errorMessage: String?
}

struct LoginView: View {
    @StateObject private var auth = AuthViewModel()

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "person.crop.circle.badge.checkmark")
                .font(.system(size: 64))
                .foregroundStyle(.accent)
            Text("Welcome")
                .font(.largeTitle).bold()
            Text("Sign in to manage your farm tasks securely.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            SignInWithAppleButton(.signIn) { request in
                // Configure requested scopes if needed
                request.requestedScopes = [.fullName, .email]
            } onCompletion: { result in
                switch result {
                case .success(let authResult):
                    if let credential = authResult.credential as? ASAuthorizationAppleIDCredential {
                        // Here you might verify the credential with your server if applicable.
                        self.auth.userIdentifier = credential.user
                        self.auth.isAuthenticated = true
                        self.auth.errorMessage = nil
                    } else {
                        self.auth.errorMessage = "Unsupported credential type"
                    }
                case .failure(let error):
                    self.auth.errorMessage = error.localizedDescription
                }
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .padding(.horizontal)

            if let error = auth.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(.horizontal)
            }

            Spacer()
            Text("We use your Apple ID for secure authentication. You can revoke access anytime from Settings.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
        }
    }
}

#Preview {
    LoginView()
}
