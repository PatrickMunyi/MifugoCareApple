// MifugoCare — WelcomeView.swift
// Sign-in: Apple first, then Google, then Email
// Klaxon Digital · March 2026

import SwiftUI
import AuthenticationServices
import GoogleSignInSwift
import GoogleSignIn


struct WelcomeView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var showEmailSheet = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [(Color("MifugoDarkGreen")), (Color("MifugoGreen")), Color(red: 0.34, green: 0.65, blue: 0.27)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                
                // App icon + glow
                ZStack {
                    Circle()
                        .fill(Color("MifugoLightGreen").opacity(0.35))
                        .frame(width: 150, height: 150)
                        .blur(radius: 20)
                    
                    Image("MifugoIcon")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 110, height: 110)
                        .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
                }
                
                Spacer().frame(height: 28)
                
                // Title
                Text("MifugoCare")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                Text("Dairy Farm Management")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.top, 4)
                
                Spacer().frame(height: 40)
                
                // Feature bullets
                FeatureSummary()
                    .padding(.horizontal, 32)
                
                Spacer()
                
                // Sign-in buttons
                VStack(spacing: 14) {
                    // 1. Sign in with Apple
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        handleAppleSignIn(result)
                    }
                    .signInWithAppleButtonStyle(.white)
                    .frame(height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
                    
                    // 2. Sign in with Google
                    Button {
                        handleGoogleSignIn()
                    } label: {
                        HStack(spacing: 12) {
                            Image("GoogleLogo")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 22, height: 22)
                            Text("Sign in with Google")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.black.opacity(0.85))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 20)
                        .frame(height: 54)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                        .shadow(color: .black.opacity(0.12), radius: 6, x: 0, y: 3)
                    }

                    // 3. Continue with Email
                    Button {
                        showEmailSheet = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "envelope.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.white.opacity(0.9))
                            Text("Continue with Email")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 20)
                        .frame(height: 54)
                        .background(Color.white.opacity(0.2))
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                                .stroke(Color.white.opacity(0.4), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 48)
            }
        }
        .sheet(isPresented: $showEmailSheet) {
            EmailSignInView()
        }
    }
    
    // MARK: - Apple Sign-In

    private func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let auth):
            if let cred = auth.credential as? ASAuthorizationAppleIDCredential {
                let name = [cred.fullName?.givenName, cred.fullName?.familyName]
                    .compactMap { $0 }.joined(separator: " ")
                let email = cred.email ?? "apple@privaterelay.appleid.com"
                vm.signIn(name: name.isEmpty ? "Apple User" : name, email: email, method: "Apple")
            }
        case .failure:
            break
        }
    }
    
    // MARK: - Google Sign-In

    private func handleGoogleSignIn() {
        // FIX: Use the modern keyWindow API — UIApplication.windows is deprecated in iOS 15+
        guard let scene = UIApplication.shared.connectedScenes
                .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let rootViewController = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            print("MIFUGO_AUTH: No rootViewController found")
            return
        }

        print("MIFUGO_AUTH: Launching Google Sign-In")

        GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController) { signInResult, error in
            if let error = error as NSError? {
                // FIX: Guard against cancellation (code -5) — do not re-trigger or log as failure
                if error.domain == "com.google.GIDSignIn" && error.code == -5 {
                    print("MIFUGO_AUTH: User cancelled Google Sign-In")
                    return
                }
                print("MIFUGO_AUTH: Google Sign-In failed: \(error.localizedDescription)")
                print("MIFUGO_AUTH: Error domain: \(error.domain), code: \(error.code)")
                print("MIFUGO_AUTH: UserInfo: \(error.userInfo)")
                return
            }

            guard let result = signInResult else {
                print("MIFUGO_AUTH: Sign-In result is nil")
                return
            }

            let user = result.user
            print("MIFUGO_AUTH: Sign-In successful")
            print("MIFUGO_AUTH: User ID: \(user.userID ?? "none")")
            print("MIFUGO_AUTH: Profile name: \(user.profile?.name ?? "none")")
            print("MIFUGO_AUTH: Profile email: \(user.profile?.email ?? "none")")

            let name  = user.profile?.name  ?? "Google User"
            let email = user.profile?.email ?? "unknown@gmail.com"
            vm.signIn(name: name, email: email, method: "Google")
        }
    }

    // MARK: - Feature Summary
    
    private struct FeatureSummary: View {
        private let features: [(String, String)] = [
            ("🐄", "Track all your animals"),
            ("✅", "Schedule daily care tasks"),
            ("🥛", "Log milk production"),
            ("🌾", "Manage farm supplies")
        ]
        
        var body: some View {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(features, id: \.0) { emoji, text in
                    HStack(spacing: 16) {
                        Text(emoji).font(.title3)
                        Text(text)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.92))
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }
    
    // MARK: - Email Sign-In Sheet
    
    struct EmailSignInView: View {
        @EnvironmentObject var vm: AppViewModel
        @Environment(\.dismiss) private var dismiss
        
        @State private var name = ""
        @State private var email = ""
        @State private var password = ""
        @State private var showPassword = false
        @State private var isSignUp = true
        
        var canProceed: Bool {
            !email.isEmpty && !password.isEmpty && (isSignUp ? !name.isEmpty : true)
        }
        
        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        Picker("", selection: $isSignUp) {
                            Text("Create Account").tag(true)
                            Text("Sign In").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .listRowBackground(Color.clear)
                        .listRowInsets(.init())
                        .padding(.vertical, 4)
                    }
                    
                    Section {
                        if isSignUp {
                            TextField("Full Name", text: $name)
                                .textContentType(.name)
                                .autocorrectionDisabled()
                        }
                        TextField("Email", text: $email)
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        
                        HStack {
                            Group {
                                if showPassword {
                                    TextField("Password", text: $password)
                                } else {
                                    SecureField("Password", text: $password)
                                }
                            }
                            .textContentType(isSignUp ? .newPassword : .password)
                            Button {
                                showPassword.toggle()
                            } label: {
                                Image(systemName: showPassword ? "eye.slash" : "eye")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    Section {
                        Button {
                            let displayName = isSignUp ? name : email.components(separatedBy: "@").first ?? "Farmer"
                            vm.signIn(name: displayName, email: email, method: "Email")
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Text(isSignUp ? "Create Account" : "Sign In")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                            }
                            .padding(.vertical, 8)
                            .background(canProceed ? Color("MifugoGreen") : Color.gray)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
                        }
                        .disabled(!canProceed)
                        .listRowBackground(Color.clear)
                        .listRowInsets(.init())
                    }
                }
                .navigationTitle(isSignUp ? "Create Account" : "Sign In")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

#Preview {
    WelcomeView().environmentObject(AppViewModel())
}
