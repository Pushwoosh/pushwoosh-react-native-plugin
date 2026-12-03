import React, { useEffect, useState } from 'react';
import { Appearance, FlatList, Modal, ScrollView, StyleSheet, Text, TouchableOpacity, View, useColorScheme } from 'react-native';
import { createNativeStackNavigator } from '@react-navigation/native-stack';
import { PushwooshInline, PushwooshInlineSlot } from 'pushwoosh-react-native-plugin/inline';

const TOP_SLOT = 'rn_inline_top';
const BOTTOM_SLOT = 'rn_inline_bottom';
const CUSTOM_SLOT = 'rn_inline_custom';
const COLOR_SCHEMES = ['app', 'system', 'light', 'dark'];
const MAX_LOG = 30;

const Button = ({ testID, title, onPress, selected }) => (
    <TouchableOpacity style={[styles.button, selected && styles.buttonSelected]} onPress={onPress} testID={testID}>
        <Text style={styles.buttonText}>{title}</Text>
    </TouchableOpacity>
);

const Section = ({ title, dark }) => <Text style={[styles.section, dark && styles.darkText]}>{title}</Text>;

const describeBanner = banner => (banner ? `${banner.bannerId} v${banner.version}` : 'empty');

// Own rendering: the banner as data, the show, click and dismiss sent by the app.
const CustomBanner = ({ banner, dark }) => {
    if (!banner) {
        return <Text style={[styles.line, dark && styles.darkText]} testID="inline-custom-empty">The slot is empty.</Text>;
    }
    return (
        <View style={styles.card} testID="inline-custom-banner">
            <Text style={styles.cardTitle}>{`${banner.bannerId} v${banner.version} (${banner.format})`}</Text>
            <Text style={styles.line}>{`payload: ${JSON.stringify(banner.payload)}`}</Text>
            <Text style={styles.line}>{`expireDate: ${banner.expireDate ? banner.expireDate.toISOString() : 'never'}, test: ${banner.isTest}`}</Text>
            {banner.html != null && <Text style={styles.line}>{`html: ${banner.html.length} characters`}</Text>}
            <View style={styles.row}>
                {/**
                 * PUSHWOOSH CODE
                 *    |   |
                 *   _|   |_
                 *   \     /
                 *    \   /
                 *     \_/
                 */}
                <Button testID="inline-track-shown" title="TRACK SHOWN" onPress={() => PushwooshInline.trackShown(banner.slotId, banner.bannerId)} />
                <Button testID="inline-track-click" title="TRACK CLICK" onPress={() => PushwooshInline.trackClick(banner.slotId, banner.bannerId, 'cta')} />
                <Button testID="inline-dismiss" title="DISMISS" onPress={() => PushwooshInline.dismiss(banner.slotId, banner.bannerId)} />
            </View>
        </View>
    );
};

// Inline banners: two slot components drawn by the native SDK (one at the top, one below the screen) and
// one slot the app draws itself through the data API.
const InlineBanners = ({ navigation }) => {
    const dark = useColorScheme() === 'dark';
    const [log, setLog] = useState([]);
    const [customBanner, setCustomBanner] = useState(null);
    const [colorScheme, setColorScheme] = useState(null);
    const [flatList, setFlatList] = useState(false);
    const [modal, setModal] = useState(false);
    const [overlay, setOverlay] = useState(false);

    const addLog = line => {
        console.log(`PW_INLINE ${line}`);
        setLog(lines => [line, ...lines].slice(0, MAX_LOG));
    };

    useEffect(() => {
        /**
         * PUSHWOOSH CODE
         *    |   |
         *   _|   |_
         *   \     /
         *    \   /
         *     \_/
         */
        const subscriptions = [
            PushwooshInline.onSlotUpdated(({ slotId, banner }) => {
                addLog(`updated ${slotId}: ${describeBanner(banner)}`);
                if (slotId === CUSTOM_SLOT) {
                    setCustomBanner(banner);
                }
            }),
            PushwooshInline.onSlotShown(({ slotId, banner }) => addLog(`shown ${slotId}: ${describeBanner(banner)}`)),
            PushwooshInline.onSlotClicked(({ slotId, banner, elementId }) =>
                addLog(`clicked ${slotId}: ${describeBanner(banner)}, element ${elementId ?? 'banner'}`)),
            PushwooshInline.onSlotDismissed(({ slotId, banner }) => addLog(`dismissed ${slotId}: ${describeBanner(banner)}`)),
        ];
        PushwooshInline.getColorScheme().then(setColorScheme);
        return () => subscriptions.forEach(subscription => subscription.remove());
    }, []);

    const readCustomBanner = async () => {
        const banner = await PushwooshInline.banner(CUSTOM_SLOT);
        addLog(`banner ${CUSTOM_SLOT}: ${banner ? JSON.stringify(banner) : 'empty'}`);
        setCustomBanner(banner);
    };

    const requestSlots = async () => {
        try {
            await PushwooshInline.requestSlots([CUSTOM_SLOT, TOP_SLOT]);
            addLog('requestSlots ok');
        } catch (error) {
            addLog(`requestSlots error ${error.code}: ${error.message}`);
        }
        await readCustomBanner();
    };

    const chooseColorScheme = async scheme => {
        await PushwooshInline.setColorScheme(scheme);
        setColorScheme(await PushwooshInline.getColorScheme());
    };

    const rows = [
        <Section key="top-title" dark={dark} title={`Slot component: ${TOP_SLOT}`} />,
        /**
         * PUSHWOOSH CODE
         *    |   |
         *   _|   |_
         *   \     /
         *    \   /
         *     \_/
         */
        <PushwooshInlineSlot key={TOP_SLOT} slotId={TOP_SLOT} testID="inline-top-slot" />,
        <Section key="scheme-title" dark={dark} title={`Banner color scheme: ${colorScheme ?? '...'}`} />,
        <View key="schemes" style={styles.row}>
            {COLOR_SCHEMES.map(scheme => (
                <Button
                    key={scheme}
                    testID={`inline-scheme-${scheme}`}
                    title={scheme.toUpperCase()}
                    selected={scheme === colorScheme}
                    onPress={() => chooseColorScheme(scheme)}
                />
            ))}
        </View>,
        <Section key="theme-title" dark={dark} title={`App theme (Appearance): ${dark ? 'dark' : 'light'}`} />,
        <View key="themes" style={styles.row}>
            <Button testID="inline-app-light" title="LIGHT" onPress={() => Appearance.setColorScheme('light')} />
            <Button testID="inline-app-dark" title="DARK" onPress={() => Appearance.setColorScheme('dark')} />
        </View>,
        <Section key="custom-title" dark={dark} title={`Own rendering through the data API: ${CUSTOM_SLOT}`} />,
        <View key="custom-actions" style={styles.row}>
            <Button testID="inline-request-slots" title="REQUEST SLOTS" onPress={requestSlots} />
            <Button testID="inline-read-banner" title="READ BANNER" onPress={readCustomBanner} />
        </View>,
        <CustomBanner key="custom-banner" banner={customBanner} dark={dark} />,
        <Section key="over-title" dark={dark} title="Over the slots: no show while they cover them" />,
        <View key="over-actions" style={styles.row}>
            <Button testID="inline-open-screen" title="OPEN SCREEN" onPress={() => navigation.navigate('InlineOver')} />
            <Button testID="inline-open-modal" title="OPEN MODAL" onPress={() => setModal(true)} />
            <Button testID="inline-open-overlay" title="OPEN JS OVERLAY" onPress={() => setOverlay(true)} />
        </View>,
        <Section key="list-title" dark={dark} title={`List: ${flatList ? 'FlatList' : 'ScrollView'}`} />,
        <View key="list-actions" style={styles.row}>
            <Button testID="inline-list-toggle" title={flatList ? 'USE SCROLLVIEW' : 'USE FLATLIST'} onPress={() => setFlatList(value => !value)} />
        </View>,
        <Section key="events-title" dark={dark} title="Events" />,
        ...log.map((line, index) => (
            <Text key={`event-${log.length - index}`} style={[styles.event, dark && styles.darkText]} testID={`inline-event-${index}`}>
                {line}
            </Text>
        )),
        <Section key="filler-title" dark={dark} title={`Scroll down for ${BOTTOM_SLOT}`} />,
        ...Array.from({ length: 14 }, (_, index) => (
            <Text key={`item-${index}`} style={[styles.item, dark && styles.darkText]}>{`Item ${index + 1}`}</Text>
        )),
        <PushwooshInlineSlot key={BOTTOM_SLOT} slotId={BOTTOM_SLOT} testID="inline-bottom-slot" />,
        <View key="bottom-space" style={styles.bottomSpace} />,
    ];

    return (
        <View style={[styles.screen, dark && styles.darkScreen]}>
            {flatList ? (
                <FlatList data={rows} renderItem={({ item }) => item} keyExtractor={item => item.key} testID="inline-list" />
            ) : (
                <ScrollView testID="inline-list">{rows}</ScrollView>
            )}
            <Modal visible={modal} animationType="slide" onRequestClose={() => setModal(false)}>
                <View style={styles.cover}>
                    <Text style={styles.line}>The slots are under this modal.</Text>
                    <Button testID="inline-close-modal" title="CLOSE MODAL" onPress={() => setModal(false)} />
                </View>
            </Modal>
            {overlay && (
                <View style={[StyleSheet.absoluteFill, styles.cover]}>
                    <Text style={styles.line}>A JS overlay: the native SDK does not see it.</Text>
                    <Button testID="inline-close-overlay" title="CLOSE OVERLAY" onPress={() => setOverlay(false)} />
                </View>
            )}
        </View>
    );
};

const ScreenOver = ({ navigation }) => (
    <View style={styles.cover}>
        <Text style={styles.line}>Go back to see the slots again.</Text>
        <Button testID="inline-go-back" title="GO BACK" onPress={() => navigation.goBack()} />
    </View>
);

const Stack = createNativeStackNavigator();

// The tab's own stack: OPEN SCREEN pushes a screen over the slots.
const Inline = () => (
    <Stack.Navigator>
        <Stack.Screen name="InlineBanners" component={InlineBanners} options={{ title: 'INLINE BANNERS' }} />
        <Stack.Screen name="InlineOver" component={ScreenOver} options={{ title: 'SCREEN OVER INLINE' }} />
    </Stack.Navigator>
);

const styles = StyleSheet.create({
    screen: {
        flex: 1,
        backgroundColor: '#ffffff',
    },
    darkScreen: {
        backgroundColor: '#121212',
    },
    darkText: {
        color: '#eeeeee',
    },
    section: {
        fontWeight: 'bold',
        paddingHorizontal: 20,
        paddingTop: 20,
        paddingBottom: 8,
        color: '#000000',
    },
    row: {
        flexDirection: 'row',
        flexWrap: 'wrap',
        paddingHorizontal: 20,
    },
    button: {
        backgroundColor: '#cccccc',
        borderRadius: 10,
        paddingVertical: 10,
        paddingHorizontal: 14,
        marginRight: 8,
        marginBottom: 8,
    },
    buttonSelected: {
        backgroundColor: '#e0c0e0',
    },
    buttonText: {
        color: '#800080',
        fontWeight: 'bold',
        textAlign: 'center',
    },
    card: {
        marginHorizontal: 20,
        padding: 12,
        borderWidth: 1,
        borderColor: '#cccccc',
        borderRadius: 5,
        backgroundColor: '#ffffff',
    },
    cardTitle: {
        fontWeight: 'bold',
        marginBottom: 4,
        color: '#000000',
    },
    line: {
        paddingHorizontal: 20,
        marginBottom: 6,
        color: '#000000',
    },
    event: {
        fontSize: 12,
        paddingHorizontal: 20,
        paddingVertical: 2,
        color: '#000000',
    },
    item: {
        paddingHorizontal: 20,
        paddingVertical: 14,
        borderBottomWidth: StyleSheet.hairlineWidth,
        borderBottomColor: '#cccccc',
        color: '#000000',
    },
    bottomSpace: {
        height: 48,
    },
    cover: {
        flex: 1,
        alignItems: 'center',
        justifyContent: 'center',
        backgroundColor: '#e0f2f1',
    },
});

export default Inline;
