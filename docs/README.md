
# Pushwoosh React Native Module #

Provides module for React Native to receive and handle push notifications for iOS and Android.

Example:

```js
var Pushwoosh = require('pushwoosh-react-native-plugin');

Pushwoosh.init({ "pw_appid" : "PUSHWOOSH_APP_ID" });

Pushwoosh.register(
  (token) => {
    console.warn("Registered for push notifications with token: " + token);
  },
  (error) => {
    console.warn("Failed to register for push notifications: " + error);
  }
);

// this event is fired when the push is received in the app
DeviceEventEmitter.addListener('pushReceived', (e: Event) => {
  console.warn("pushReceived: " + JSON.stringify(e));
});

// this event is fired when user clicks on notification
DeviceEventEmitter.addListener('pushOpened', (e: Event) => {
  console.warn("pushOpened: " + JSON.stringify(e));
});
```

<br>
<h3>Summary</h3>
<hr />
<table width=100% style='background-color:#0EA7ED;'>
<tbody>
<tr>
<th align="left" colspan="2"><strong>Functions</strong></th>
</tr>
<tr class="even"><td><a href="#init">init(config, success, fail)</a></td></tr>
<tr class="odd"><td><a href="#register">register(success, fail)</a></td></tr>
<tr class="even"><td><a href="#unregister">unregister(success, fail)</a></td></tr>
<tr class="odd"><td><a href="#settags">setTags(tags, success, fail)</a></td></tr>
<tr class="even"><td><a href="#gettags">getTags(success, fail)</a></td></tr>
<tr class="odd"><td><a href="#getpushtoken">getPushToken(success)</a></td></tr>
<tr class="even"><td><a href="#gethwid">getHwid(success)</a></td></tr>
<tr class="odd"><td><a href="#setuserid">setUserId(userId, success, fail)</a></td></tr>
<tr class="even"><td><a href="#setemails">setEmails(emails, success, fail)</a></td></tr>
<tr class="odd"><td><a href="#setuseremails">setUserEmails(userId, emails, success, fail)</a></td></tr>
<tr class="even"><td><a href="#postevent">postEvent(event, attributes)</a></td></tr>
<tr class="odd"><td><a href="#setapplicationiconbadgenumber">setApplicationIconBadgeNumber(badgeNumber)</a></td></tr>
<tr class="even"><td><a href="#getapplicationiconbadgenumber">getApplicationIconBadgeNumber(callback)</a></td></tr>
<tr class="odd"><td><a href="#addtoapplicationiconbadgenumber">addToApplicationIconBadgeNumber(badgeNumber)</a></td></tr>
<tr class="even"><td><a href="#setmultinotificationmode">setMultiNotificationMode(on)</a></td></tr>
<tr class="odd"><td><a href="#setlightscreenonnotification">setLightScreenOnNotification(on)</a></td></tr>
<tr class="even"><td><a href="#setenableled">setEnableLED(on)</a></td></tr>
<tr class="odd"><td><a href="#setcolorled">setColorLED(color)</a></td></tr>
<tr class="even"><td><a href="#setsoundtype">setSoundType(type)</a></td></tr>
<tr class="odd"><td><a href="#setvibratetype">setVibrateType(type)</a></td></tr>
<tr class="even"><td><a href="#presentinboxui">presentInboxUI()</a></td></tr>
<tr class="odd"><td><a href="#gettabs">getTabs()</a></td></tr>
<tr class="even"><td><a href="#setcommunicationenabled">setCommunicationEnabled()</a></td></tr>
<tr class="odd"><td><a href="#enableHuaweiPushNotifications">enableHuaweiPushNotifications()</a></td></tr>
<tr class="even"><td><a href="#registersmsnumber">registerSMSNumber(phoneNumber)</a></td></tr>
<tr class="odd"><td><a href="#registerwhatsappnumber">registerWhatsappNumber(phoneNumber)</a></td></tr>
<tr class="even"><td><a href="#setreverseproxy">setReverseProxy(url, headers)</a></td></tr>
<tr>
<th align="left" colspan="2"><strong>Events</strong></th>
</tr>
<tr class="odd"><td><a href="#pushopened">pushOpened</a></td></tr>
<tr class="even"><td><a href="#pushreceived">pushReceived</a></td></tr>
</tbody>
</table>
<hr />


### init

```js
init(config, success, fail)
```

Initializes Pushwoosh module with application id.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>object</td><td><b>config</b></td><td>Pushwoosh initialization config.</td></tr>
<tr class="even"><td>string</td><td><b>config.pw_appid</b></td><td>Pushwoosh application id.</td></tr>
<tr class="even"><td>string</td><td><b>config.pw_notification_handling</b></td><td>(optional) To use custom notification handling on iOS specify the parameter "pw_notification_handling" to "CUSTOM".</td></tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) initialization success callback.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) initialization failure callback.</td></tr>
</tbody>
</table>

### register

```js
register(success, fail)
```

Registers current device for push notifications.


<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) registration success callback. Receives push token as parameter.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) registration failure callback.</td></tr>
</tbody>
</table>

NOTE: if user does not allow application to receive push notifications and `UIBackgroundModes remote-notificaion` is not set in **Info.plist** none of these callbacks will be called.


### unregister

```js
unregister(success, fail)
```

Unregisters current deivce from receiving push notifications.


<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) deregistration success callback.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) deregistration failure callback.</td></tr>
</tbody>
</table>


### setTags

```js
setTags(tags, success, fail)
```

Set tags associated with current device and application.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>object</td><td><b>tags</b></td><td>Tags associated with current device.</td></tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) method success callback.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) method failure callback.</td></tr>
</tbody>
</table>

Example:

```js
Pushwoosh.setTags({ "string_tag" : "Hello world", "int_tag" : 42, "list_tag":["hello", "world"]});
```


### getTags

```js
getTags(success, fail)
```

Get tags associated with current device and application.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) method success callback. Receives object containing tags as parameter.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) method failure callback.</td></tr>
</tbody>
</table>

Example:

```js
Pushwoosh.getTags(
    function(tags)
    {
        console.warn('tags for the device: ' + JSON.stringify(tags));
    },
    function(error)
    {
        console.warn('get tags error: ' + JSON.stringify(error));
    }
);
```


### getPushToken

```js
getPushToken(success)
```

Returns push token or null if device is not registered for push notifications.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>Method success callback. Receives push token as parameter.</td></tr>
</tbody>
</table>


### getHwid

```js
getHwid(success)
```

Returns Pushwoosh HWID used for communications with Pushwoosh API.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>Method success callback. Receives Pushwoosh HWID as parameter.</td></tr>
</tbody>
</table>


### setUserId

```js
setUserId(userId, success, fail)
```

Set User indentifier. This could be Facebook ID, username or email, or any other user ID.
This allows data and events to be matched across multiple user devices.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>string</td><td><b>userId</b></td><td>Identifier of currently logged in user</td></tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) method success callback.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) method failure callback.</td></tr>
</tbody>
</table>


### setEmails

```js
setEmails(emails, success, fail)
```

Registers email address(es) for the current user. The addresses are associated with the user identifier currently set on the device; if `setUserId` was never called, the device HWID is used as the identifier. Use `setUserEmails` to set the user identifier and the addresses in a single call.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>array</td><td><b>emails</b></td><td>Array of email addresses associated with the current user.</td></tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) method success callback.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) method failure callback.</td></tr>
</tbody>
</table>

Example:

```js
Pushwoosh.setEmails(["user@example.com"],
    function() { console.warn("setEmails success"); },
    function(error) { console.warn("setEmails failed: " + error); }
);
```


### setUserEmails

```js
setUserEmails(userId, emails, success, fail)
```

Registers email address(es) for a specific user identifier. The method sets the user identifier and registers the addresses in a single call, so data and events can be matched across multiple channels (push, email) for the same user. A separate `setUserId` call is not required.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>string</td><td><b>userId</b></td><td>Identifier of currently logged in user</td></tr>
<tr class="even"><td>array</td><td><b>emails</b></td><td>Array of email addresses associated with the user.</td></tr>
<tr class="even"><td>function</td><td><b>success</b></td><td>(optional) method success callback.</td></tr>
<tr class="even"><td>function</td><td><b>fail</b></td><td>(optional) method failure callback.</td></tr>
</tbody>
</table>

Example:

```js
Pushwoosh.setUserEmails("user-123", ["user@example.com"],
    function() { console.warn("setUserEmails success"); },
    function(error) { console.warn("setUserEmails failed: " + error); }
);
```


### postEvent

```js
postEvent(event, attributes)
```

Post events for In-App Messages. This can trigger In-App message display as specified in Pushwoosh Control Panel.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>string</td><td><b>event</b></td><td>Event name.</td></tr>
<tr class="even"><td>object</td><td><b>attributes</b></td><td>Additional event data.</td></tr>
</tbody>
</table>


Example:

```js
Pushwoosh.postEvent("buttonPressed", { "buttonNumber" : "4", "buttonLabel" : "Banner" })
```


### setApplicationIconBadgeNumber

```js
setApplicationIconBadgeNumber(badgeNumber)
```
**[android, ios]**  
Set application icon badge number.

|Parameter|Description|
|-|-|
|badgeNumber|Icon badge number|


### getApplicationIconBadgeNumber

```js
getApplicationIconBadgeNumber(callback: Function)
```
**[android, ios]**  
Returns application icon badge number.


### addToApplicationIconBadgeNumber

```js
addToApplicationIconBadgeNumber(badgeNumber: number)
```
**[android, ios]**  
Adds value to application icon badge.

|Parameter|Description|
|-|-|
|badgeNumber|Incremental icon badge number|


### setMultiNotificationMode

```js
setMultiNotificationMode(on: boolean)
```
**[android]**  
Allows multiple notifications to be displayed in the Android Notification Center.

|Parameter|Description|
|-|-|
|on|Enable/disable multiple notifications (is disabled by default)|


### setLightScreenOnNotification

```js
setLightScreenOnNotification(on: boolean)
```
**[android]**  
Turns screen on when notification arrives.

|Parameter|Description|
|-|-|
|on|Enable/disable screen unlock (is disabled by default)|


### setEnableLED

```js
setEnableLED(on: boolean)
```
**[android]**  
Enables LED blinking when notification arrives and display is off.

|Parameter|Description|
|-|-|
|on|Enable/disable LED blink (disabled by default)|


### setColorLED

```js
setColorLED(color: number)
```
**[android]**  
Set led color. Use with [setEnableLED](#setenableled).

|Parameter|Description|
|-|-|
|color|LED color in ARGB integer format|


### setSoundType

```js
setSoundType(type: number)
```
**[android]**  
Sets default sound for incoming push notifications.

|Parameter|Description|
|-|-|
|type|Sound type (0 – default, 1 – no sound, 2 – always)|


### setVibrateType

```js
setVibrateType(type: number)
```
**[android]**  
Sets default vibration mode for incoming push notifications.

|Parameter|Description|
|-|-|
|type|Vibration type (0 – default, 1 – no vibration, 2 – always)|

### presentInboxUI

```js
presentInboxUI(style?: Object)
```

**[android, ios]**  
Opens [Inbox](https://www.pushwoosh.com/docs/message-inbox) screen. On iOS it is the InboxKit screen (iOS 15 or newer): the title comes from the `barTitle` style key ("Inbox" if not set), the system close button is on the right, and a second call while the Inbox is shown is ignored.

Colors are numbers from `processColor`, images are `Image.resolveAssetSource(...)` objects. Keys that are not set keep the defaults.

|Style key|Platform|
|-|-|
|`dateFormat`, `listEmptyMessage`, `listErrorMessage`, `accentColor`, `backgroundColor`, `titleColor`, `descriptionColor`, `dateColor`, `defaultImageIcon`, `barBackgroundColor`, `barAccentColor`, `barTextColor`|android, ios (`defaultImageIcon` is the card image placeholder on iOS)|
|`defaultTextColor`|ios only (the title and description color when `titleColor` / `descriptionColor` are not set)|
|`highlightColor`, `dividerColor`, `listEmptyImage`, `listErrorImage`|android; not supported on iOS|
|`unreadImage`|not supported on iOS or Android|
|`readTitleColor`, `readDescriptionColor`, `readDateColor`|android only|
|`swipeToDeleteEnabled`, `automaticReadOnDisplay`, `automaticReadOnDisappear`, `enableDarkTheme`, `pinningEnabled`, `pinIndicatorVisible`, `pinIndicatorColor`, `pinIndicatorImage`, `inlineButtonsEnabled`, `buttonTextColor`, `buttonBackgroundColor`, `buttonFontSize`, `buttonCornerRadius`, `handleMessageTap`, `barTitle`|ios only|

Dark theme on iOS: with no style the Inbox follows the system theme; any of `backgroundColor`, `titleColor`, `descriptionColor`, `dateColor`, `defaultTextColor` without `enableDarkTheme` keeps it light; `enableDarkTheme` set to `true` or `false` wins. With a dark `backgroundColor` also set a light `barTextColor` or a light `barBackgroundColor`, otherwise the Inbox title is not visible.

Messages that are shown are marked as read on iOS (`automaticReadOnDisplay` is on by default). `handleMessageTap: true` makes the SDK skip its own action for a tap on a card or a button; the `inboxMessageTap` event is sent for every card and button tap regardless of the flag. With `handleMessageTap: true` a tap on a card or on any of its buttons still marks the message as read, and the event still comes. A tap on a video preview plays the video and sends no event when the message has no link or rich media of its own; on a message with a link or rich media it is a tap on the card: the event is sent and `handleMessageTap` applies.

Breaking changes when upgrading from an earlier plugin version:

- The plugin requires iOS 15 or newer. If your app targets a lower version (the default of some React Native versions, for example 13.4 in the 0.74 and 0.75 templates), raise `platform :ios` in the Podfile and the iOS deployment target of the app to 15.0, or `pod install` fails.
- If you added `PushwooshInboxBundle.bundle` to the Xcode project by hand following the old instructions, remove that reference: it is no longer used, and the script `add_inbox_ios_resources.js` no longer exists.
- On the trunk pods, an app extension whose target uses `pod 'PushwooshXCFramework'` must also take `pod 'PushwooshXCFramework/PushwooshInboxKit'`.

### getTabs

```js
getTabs(): Promise<{ id: string, title: string }[]>
```

**[android, ios]**  
Returns the Inbox tabs in server order, without the "All" tab, and `[]` when there are none. On iOS the tabs need native iOS SDK 7.3 or newer, which both the Swift package and the CocoaPods trunk pods (7.3.1) bring; with plugin 7.0.9 and older on the trunk pods iOS returns an empty array. Tabs reflect the last Inbox load.

### setCommunicationEnabled

```js
setCommunicationEnabled(on: boolean)
```
**[android, ios]**  
A binary method enabling/disabling all communication with Pushwoosh. The boolean value is false unsubscribes the device from receiving push notifications and stops in-app messages download. The value true reverses the effect.



### enableHuaweiPushNotifications

```js
enableHuaweiPushNotifications()
```
**[android]**  
Enables Huawei push messaging. Requires configured Huawei platform for your Pushwoosh application. See the <a href="https://docs.pushwoosh.com/platform-docs/pushwoosh-sdk/android-push-notifications/huawei-integration/huawei-in-react-native">integration guide</a>.

### registerSMSNumber

```js
registerSMSNumber(phoneNumber)
```
**[android, ios]**  
Registers phone number associated to the current user.
SMS numbers must be in E.164 format (e.g., "+1234567890") and be valid.

### registerWhatsappNumber

```js
registerWhatsappNumber(phoneNumber)
```
**[android, ios]**  
Registers WhatsApp number associated to the current user.
WhatsApp numbers must be in E.164 format (e.g., "+1234567890") and be valid.

### setReverseProxy

```js
setReverseProxy(url, headers)
```
**[android, ios]**
Routes all SDK network requests through a reverse proxy server. Must be called before `init()`.

<table width=100% style='background-color:#0EA7ED;'>
<colgroup>
<col width="10%" />
<col width="20%" />
<col width="70%" />
</colgroup>
<tbody>
<tr>
<th align="left" colspan="3"><strong>Parameters</strong></th>
</tr>
<tr class="even"><td>string</td><td><b>url</b></td><td>Reverse proxy URL.</td></tr>
<tr class="even"><td>object</td><td><b>headers</b></td><td>(optional) Custom HTTP headers for all requests.</td></tr>
</tbody>
</table>

**Prerequisites:**
- **Android:** add `<meta-data android:name="com.pushwoosh.allow_reverse_proxy" android:value="true" />` to AndroidManifest.xml
- **iOS:** add `Pushwoosh_ALLOW_REVERSE_PROXY = YES` to Info.plist

Example:

```js
Pushwoosh.setReverseProxy("https://your-proxy.example.com/", { "X-Proxy-Auth": "my-token" });
Pushwoosh.init({ "pw_appid": "XXXXX-XXXXX" });
```

### pushReceived

```js
DeviceEventEmitter.addListener('pushReceived', (e: Event) => {
  console.warn("pushReceived: " + JSON.stringify(e));
  // shows a push is received. Implement passive reaction to a push, such as UI update or data download.
});
```
**[android, ios]**  
Push notification received event is fired when push is received in app.


### pushOpened

```js
DeviceEventEmitter.addListener('pushOpened', (e: Event) => {
  console.warn("pushOpened: " + JSON.stringify(e));
  // shows a user tapped the notification. Implement user interaction, such as showing push details.
});
```
**[android, ios]**  
Push notification opened event is fired when user clicks on push notification.


### inboxMessageTap

```js
DeviceEventEmitter.addListener('inboxMessageTap', (message) => {
  console.warn("inboxMessageTap: " + JSON.stringify(message));
});
```
**[ios]**  
Fired when the user taps an Inbox card or one of its buttons. The payload is the message as `loadMessages` returns it (`type`, `imageUrl`, `code`, `title`, `message`, `sendDate`, `isRead`, `isActionPerformed`, `customData`) plus `tappedButton` (`title`, `action` (`openURL`, `dismiss`, `markRead` or `custom`), `url?`, `payload?`) when a button was tapped. It is sent regardless of `handleMessageTap`. A tap on a video preview plays the video and sends no event when the message has no link or rich media of its own; on a message with a link or rich media it is a card tap and sends the event.
