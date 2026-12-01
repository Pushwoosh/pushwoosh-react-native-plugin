declare module 'pushwoosh-react-native-plugin' {
  interface PushwooshConfig {
    pw_appid: string;
    pw_notification_handling?: string;
  }
  type LocalNotification = {
    msg: string;
    seconds: number;
    userData?: Object;
  }

  type PushwooshTags = Record<string, string | number | string[] | number[] | boolean>

  interface Pushwoosh {
    //general interaction with Pushwoosh
    setReverseProxy(url: string, headers?: Record<string, string>): void;
    init(config: PushwooshConfig, success?: () => void, fail?: () => void): void;
    createLocalNotification(notification: LocalNotification): void;
    clearLocalNotification(): void;
    clearNotificationCenter(): void;
    register(success?: (token: string) => void, fail?: (error: Error) => void): void;
    unregister(success?: (token: string) => void, fail?: (error: Error) => void): void;
    onPushOpen(callback: () => void, fail?: ()=> void): void; 
    setTags(
      tags: PushwooshTags,
      success?: () => void,
      fail?: (error: Error) => void
    ): void;
    getTags(success: (tags: PushwooshTags) => void, fail?: (error: Error) => void): void;
    setShowPushnotificationAlert(showAlert: boolean): void;
    getShowPushnotificationAlert(callback: (willShow: boolean) => void): void;
    getPushToken(success?: (token: string) => void): void;
    getHwid(success: (hwid: string) => void): void;
    getUserId(success: (userId: string) => void): void;
    setUserId(userId: string, success?: ()=> void, fail?: (error: Error) => void): void;
    postEvent(event: string, attributes?: Record<string, string>): void;
    enableHuaweiPushNotifications(): void;

    //email methods
    setUserEmails(userId: string, emails: (string | string[]), success?: () => void, fail?: (error: string) => void): void;
    setEmails(emails: (string | string[]), success?: () => void, fail?: (error: string) => void): void; 
    //SMS and WhatsApp methods
    registerSMSNumber(phoneNumber: string): void;
    registerWhatsappNumber(phoneNumber: string): void;
    //badge methods
    setApplicationIconBadgeNumber(badgeNumber: number): void;
    getApplicationIconBadgeNumber(callback: (badge: number) => void): void;
    addToApplicationIconBadgeNumber(badgeNumber: number): void;

    //Notification appearance
    setMultiNotificationMode(on: boolean): void;
    setLightScreenOnNotification(on: boolean): void;
    setEnableLED(on: boolean): void;
    setColorLED(color: number): void;
    setSoundType(type: number): void;
    setVibrateType(type: number): void;
    setNotificationIconBackgroundColor(color: string): void;
    setLanguage(language: string): void;

    //Inbox API
    presentInboxUI(style?: Pushwoosh.InboxStyle | Object): void;
    messagesWithNoActionPerformedCount(callback: (result: number) => void): void;
    unreadMessagesCount(callback: (result: number) => void): void;
    messagesCount(callback: (result: number) => void): void;
    loadMessages(success: (notifications: Pushwoosh.InboxNotification[]) => void, fail?: (error: Error) => void): void;
    getTabs(): Promise<Pushwoosh.InboxTab[]>;
    readMessage(id: string): void;
    readMessages(ids: string[]): void;
    deleteMessage(id: string): void;
    deleteMessages(ids: string[]): void;
    performAction(id: string): void;

    //Communication methods
    isCommunicationEnabled(success: (isEnabled: boolean)=> void): void;
    setCommunicationEnabled(enabled: boolean, success?: () => void, fail?: (error: Error) => void): void;

    //Rich Media presentation style
    setRichMediaType(type: number): void;
    getRichMediaType(callback: (type: number) => void): void;
    RichMediaStyle: { MODAL: number; LEGACY: number };
  }

  const Pushwoosh: Pushwoosh;

  namespace Pushwoosh {
    export type InboxTab = {
      id: string;
      title: string;
    };

    export type InboxStyle = {
      dateFormat?: string;
      defaultImageIcon?: Object;
      unreadImage?: Object;
      listErrorImage?: Object;
      listEmptyImage?: Object;
      listErrorMessage?: string;
      listEmptyMessage?: string;
      defaultTextColor?: number;
      accentColor?: number;
      backgroundColor?: number;
      highlightColor?: number;
      titleColor?: number;
      readTitleColor?: number;
      descriptionColor?: number;
      readDescriptionColor?: number;
      dateColor?: number;
      readDateColor?: number;
      dividerColor?: number;
      barBackgroundColor?: number;
      barAccentColor?: number;
      barTextColor?: number;
      // iOS only
      swipeToDeleteEnabled?: boolean;
      automaticReadOnDisplay?: boolean;
      automaticReadOnDisappear?: boolean;
      enableDarkTheme?: boolean;
      pinningEnabled?: boolean;
      pinIndicatorVisible?: boolean;
      pinIndicatorColor?: number;
      pinIndicatorImage?: Object;
      inlineButtonsEnabled?: boolean;
      buttonTextColor?: number;
      buttonBackgroundColor?: number;
      buttonFontSize?: number;
      buttonCornerRadius?: number;
      handleMessageTap?: boolean;
      barTitle?: string;
      [key: string]: unknown;
    };

    export type InboxNotification = {
      code: string;
      title?: string;
      message?: string;
      imageUrl?: string;
      sendDate?: string;
      type?: number;
      bannerUrl?: string;
      customData?: Object;
      isRead?: boolean;
      actionParams?: Object;
      isActionPerformed?: boolean;
    }

    export type InboxTappedButton = {
      title: string;
      action: 'openURL' | 'dismiss' | 'markRead' | 'custom';
      url?: string;
      payload?: Record<string, unknown>;
    };

    // Payload of the iOS-only "inboxMessageTap" DeviceEventEmitter event.
    export type InboxMessageTapEvent = InboxNotification & {
      tappedButton?: InboxTappedButton;
    };
  }
  export = Pushwoosh;
}
