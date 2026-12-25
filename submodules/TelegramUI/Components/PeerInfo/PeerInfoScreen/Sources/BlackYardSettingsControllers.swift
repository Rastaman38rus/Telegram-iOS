import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import AccountContext
import ItemListUI
import PresentationDataUtils
import OverlayStatusController

private let blackYardLobbyUsername = "LobbyYard_bot"
private let blackYardEscrowUsername = "escrowby_bot"

// MARK: - BY Settings

private enum BYSettingsSection: Int32 {
    case info
}

private enum BYSettingsEntry: ItemListNodeEntry {
    case header(PresentationTheme, String)
    case info(PresentationTheme, String)

    var section: ItemListSectionId {
        switch self {
        case .header, .info:
            return BYSettingsSection.info.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .header:
            return 0
        case .info:
            return 1
        }
    }

    static func ==(lhs: BYSettingsEntry, rhs: BYSettingsEntry) -> Bool {
        switch lhs {
        case let .header(lhsTheme, lhsText):
            if case let .header(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .info(lhsTheme, lhsText):
            if case let .info(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        }
    }

    static func <(lhs: BYSettingsEntry, rhs: BYSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        switch self {
        case let .header(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .info(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

public func bySettingsController(context: AccountContext) -> ViewController {
    let signal = context.sharedContext.presentationData
    |> deliverOnMainQueue
    |> map { presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let entries: [BYSettingsEntry] = [
            .header(presentationData.theme, "BLACK YARD"),
            .info(presentationData.theme, "Кастомные настройки Black Yard появятся здесь.")
        ]
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("Настройки BY"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, animateChanges: false)
        return (controllerState, (listState, NSObject()))
    }
    return ItemListController(context: context, state: signal)
}

// MARK: - Black Yard

private final class BlackYardControllerArguments {
    let openBot: (String) -> Void

    init(openBot: @escaping (String) -> Void) {
        self.openBot = openBot
    }
}

private enum BlackYardSection: Int32 {
    case bots
}

private enum BlackYardEntry: ItemListNodeEntry {
    case lobby(PresentationTheme, String)
    case escrow(PresentationTheme, String)

    var section: ItemListSectionId {
        switch self {
        case .lobby, .escrow:
            return BlackYardSection.bots.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .lobby:
            return 0
        case .escrow:
            return 1
        }
    }

    static func ==(lhs: BlackYardEntry, rhs: BlackYardEntry) -> Bool {
        switch lhs {
        case let .lobby(lhsTheme, lhsText):
            if case let .lobby(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        case let .escrow(lhsTheme, lhsText):
            if case let .escrow(rhsTheme, rhsText) = rhs, lhsTheme === rhsTheme, lhsText == rhsText {
                return true
            } else {
                return false
            }
        }
    }

    static func <(lhs: BlackYardEntry, rhs: BlackYardEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! BlackYardControllerArguments
        switch self {
        case let .lobby(_, text):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesSettings.bot, title: text, label: "", sectionId: self.section, style: .blocks, action: {
                arguments.openBot(blackYardLobbyUsername)
            })
        case let .escrow(_, text):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesSettings.bot, title: text, label: "", sectionId: self.section, style: .blocks, action: {
                arguments.openBot(blackYardEscrowUsername)
            })
        }
    }
}

public func blackYardController(context: AccountContext) -> ViewController {
    let resolveDisposable = MetaDisposable()
    weak var weakController: ViewController?
    let arguments = BlackYardControllerArguments(openBot: { username in
        guard let controller = weakController else {
            return
        }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let statusController = OverlayStatusController(theme: presentationData.theme, type: .loading(cancelled: {
            resolveDisposable.set(nil)
        }))
        controller.present(statusController, in: .window(.root))
        resolveDisposable.set((context.engine.peers.resolvePeerByName(name: username, referrer: nil)
        |> mapToSignal { result -> Signal<EnginePeer?, NoError> in
            guard case let .result(result) = result else {
                return .complete()
            }
            return .single(result)
        }
        |> deliverOnMainQueue).startStrict(next: { [weak statusController] peer in
            statusController?.dismiss()
            if let peer = peer, let navigationController = controller.navigationController as? NavigationController {
                context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
            }
        }))
    })

    let signal = context.sharedContext.presentationData
    |> deliverOnMainQueue
    |> map { presentationData -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let entries: [BlackYardEntry] = [
            .lobby(presentationData.theme, "Лобби"),
            .escrow(presentationData.theme, "Гарант Бот")
        ]
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("Black Yard"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, animateChanges: false)
        return (controllerState, (listState, arguments))
    }
    let controller = ItemListController(context: context, state: signal)
    weakController = controller
    return controller
}
