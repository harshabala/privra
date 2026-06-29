//
//  EmptyStateView.swift
//  Privra
//
//  Reusable UI component for displaying empty states across the application.
//

import SwiftUI

@MainActor
struct EmptyStateView: View {
    let title: String
    let subtitle: String
    let systemImage: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    
    var body: some View {
        VStack(spacing: PrivraSpacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(Color.privraAccent.opacity(0.8))
                .padding()
                .background(Color.privraSurface)
                .clipShape(Circle())
            
            Text(title)
                .font(.privraTitle)
                .foregroundStyle(Color.privraText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.privraBody)
                .foregroundStyle(Color.privraSecondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 320)
            
            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.privraCaption)
                        .padding(.horizontal, PrivraSpacing.md)
                        .padding(.vertical, PrivraSpacing.sm)
                        .background(Color.privraAccent)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: PrivraRadius.sm))
                }
                .buttonStyle(PrivraButtonStyle())
                .padding(.top, PrivraSpacing.sm)
            }
        }
        .padding(PrivraSpacing.xl)
    }
}
