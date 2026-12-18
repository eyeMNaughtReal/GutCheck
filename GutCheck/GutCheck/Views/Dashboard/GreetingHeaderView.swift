import SwiftUI

struct GreetingHeaderView: View {
    @Environment(LocalUserService.self) var userService
    @Environment(AppRouter.self) var router

    /// "Good morning/afternoon/evening" based on the current hour.
    private var timeOfDayGreeting: String {
        switch Calendar.current.component(.hour, from: Date.now) {
        case 0..<12:  return "Good morning"
        case 12..<17: return "Good afternoon"
        default:      return "Good evening"
        }
    }

    private var displayName: String {
        guard let user = userService.currentUser else { return "" }
        let name = user.fullName.trimmingCharacters(in: .whitespaces)
        return user.firstName.isEmpty ? name : user.firstName
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text("GutCheck").font(.headline).foregroundStyle(ColorTheme.primary)
                Spacer()
                NavigationLink(value: AppDestination.settings) {
                    Image(systemName: "gearshape").frame(width: 44, height: 44)
                }.accessibilityLabel("Settings")
                ProfileAvatarButton(user: userService.currentUser, size: 36) {
                    router.showProfile()
                }.frame(minWidth: 44, minHeight: 44)
            }
            Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                .font(.subheadline).foregroundStyle(ColorTheme.secondaryText)
            Text(displayName.isEmpty ? "\(timeOfDayGreeting)!" : "\(timeOfDayGreeting), \(displayName).")
                .font(.title2.bold()).accessibilityAddTraits(.isHeader)
        }
    }
}
