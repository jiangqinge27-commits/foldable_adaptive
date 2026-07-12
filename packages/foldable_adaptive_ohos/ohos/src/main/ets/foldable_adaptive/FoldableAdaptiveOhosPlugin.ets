import {
  AbilityAware,
  AbilityPluginBinding,
  Any,
  BinaryMessenger,
  EventChannel,
  EventSink,
  FlutterManager,
  FlutterPlugin,
  FlutterPluginBinding,
  Log,
  MethodCall,
  MethodCallHandler,
  MethodChannel,
  MethodResult,
  StreamHandler,
} from '@ohos/flutter_ohos';
import UIAbility from '@ohos.app.ability.UIAbility';
import display from '@ohos.display';
import window from '@ohos.window';
import { FoldStatusMapper } from './FoldStatusMapper';

const TAG: string = 'FoldableAdaptiveOhosPlugin';
const METHOD_CHANNEL_NAME: string = 'dev.foldable_adaptive/methods';
const EVENT_CHANNEL_NAME: string = 'dev.foldable_adaptive/events';

export default class FoldableAdaptiveOhosPlugin implements FlutterPlugin, MethodCallHandler, AbilityAware, StreamHandler {
  private methodChannel: MethodChannel | null = null;
  private eventChannel: EventChannel | null = null;
  private eventSink: EventSink | null = null;
  private ability: UIAbility | null = null;
  private mainWindow: window.Window | null = null;
  private listenerWindow: window.Window | null = null;
  private foldStatusListenerRegistered: boolean = false;
  private displayAddListenerRegistered: boolean = false;
  private displayRemoveListenerRegistered: boolean = false;
  private displayChangeListenerRegistered: boolean = false;
  private windowSizeListenerRegistered: boolean = false;
  private windowRectListenerRegistered: boolean = false;

  private foldStatusChangeCallback: (status: display.FoldStatus) => void = (status: display.FoldStatus): void => {
    this.handleFoldStatusChanged(status);
  };

  private displayAddCallback: (displayId: number) => void = (displayId: number): void => {
    this.handleDisplayChanged(displayId);
  };

  private displayRemoveCallback: (displayId: number) => void = (displayId: number): void => {
    this.handleDisplayChanged(displayId);
  };

  private displayChangeCallback: (displayId: number) => void = (displayId: number): void => {
    this.handleDisplayChanged(displayId);
  };

  private windowSizeChangeCallback: (size: window.Size) => void = (size: window.Size): void => {
    this.handleWindowSizeChanged(size);
  };

  private windowRectChangeCallback: (options: window.RectChangeOptions) => void = (options: window.RectChangeOptions): void => {
    this.handleWindowRectChanged(options);
  };

  getUniqueClassName(): string {
    return 'FoldableAdaptiveOhosPlugin';
  }

  onAttachedToEngine(binding: FlutterPluginBinding): void {
    const messenger: BinaryMessenger = binding.getBinaryMessenger();
    this.methodChannel = new MethodChannel(messenger, METHOD_CHANNEL_NAME);
    this.methodChannel.setMethodCallHandler(this);
    this.eventChannel = new EventChannel(messenger, EVENT_CHANNEL_NAME);
    this.eventChannel.setStreamHandler(this);
  }

  onDetachedFromEngine(binding: FlutterPluginBinding): void {
    this.cleanup();
    if (this.methodChannel !== null) {
      this.methodChannel.setMethodCallHandler(null);
      this.methodChannel = null;
    }
    if (this.eventChannel !== null) {
      binding.getBinaryMessenger().setMessageHandler(EVENT_CHANNEL_NAME, null);
      this.eventChannel = null;
    }
  }

  onAttachedToAbility(binding: AbilityPluginBinding): void {
    this.detachAbility();
    this.ability = binding.getAbility();
    this.attachWindow();
    this.registerListeners();
    this.sendSnapshotIfListening();
  }

  onDetachedFromAbility(): void {
    this.detachAbility();
  }

  onMethodCall(call: MethodCall, result: MethodResult): void {
    if (call.method === 'getSnapshot') {
      const snapshot: Map<string, Object> = this.buildSnapshot();
      result.success(snapshot);
    } else {
      result.notImplemented();
    }
  }

  onListen(args: Any, events: EventSink): void {
    if (this.eventSink !== null) {
      return;
    }
    this.eventSink = events;
    this.registerListeners();
    this.sendSnapshotToSink();
  }

  onCancel(args: Any): void {
    this.unregisterListeners();
    this.eventSink = null;
  }

  private cleanup(): void {
    this.unregisterListeners();
    this.eventSink = null;
    this.ability = null;
    this.mainWindow = null;
  }

  private detachAbility(): void {
    this.unregisterListeners();
    this.ability = null;
    this.mainWindow = null;
  }

  private attachWindow(): void {
    if (this.ability === null) {
      this.mainWindow = null;
      return;
    }
    try {
      const windowStage: window.WindowStage = FlutterManager.getInstance().getWindowStage(this.ability);
      this.mainWindow = windowStage.getMainWindowSync();
    } catch (e) {
      Log.e(TAG, 'Failed to attach main window', e);
      this.mainWindow = null;
    }
  }

  private registerListeners(): void {
    if (this.ability === null || this.mainWindow === null || this.eventSink === null) {
      return;
    }
    const activeWindow: window.Window = this.mainWindow;
    if (this.listenerWindow !== null && this.listenerWindow !== activeWindow) {
      this.unregisterListeners();
    }

    if (!this.foldStatusListenerRegistered) {
      try {
        display.on('foldStatusChange', this.foldStatusChangeCallback);
        this.foldStatusListenerRegistered = true;
      } catch (e) {
        Log.e(TAG, 'Failed to register fold status listener', e);
      }
    }
    if (!this.displayAddListenerRegistered) {
      try {
        display.on('add', this.displayAddCallback);
        this.displayAddListenerRegistered = true;
      } catch (e) {
        Log.e(TAG, 'Failed to register display add listener', e);
      }
    }
    if (!this.displayRemoveListenerRegistered) {
      try {
        display.on('remove', this.displayRemoveCallback);
        this.displayRemoveListenerRegistered = true;
      } catch (e) {
        Log.e(TAG, 'Failed to register display remove listener', e);
      }
    }
    if (!this.displayChangeListenerRegistered) {
      try {
        display.on('change', this.displayChangeCallback);
        this.displayChangeListenerRegistered = true;
      } catch (e) {
        Log.e(TAG, 'Failed to register display change listener', e);
      }
    }
    if (this.listenerWindow !== null && this.listenerWindow !== activeWindow) {
      Log.e(TAG, 'Previous window listeners could not be removed');
      return;
    }
    this.listenerWindow = activeWindow;
    if (!this.windowSizeListenerRegistered) {
      try {
        activeWindow.on('windowSizeChange', this.windowSizeChangeCallback);
        this.windowSizeListenerRegistered = true;
      } catch (e) {
        Log.e(TAG, 'Failed to register window size listener', e);
      }
    }
    if (!this.windowRectListenerRegistered) {
      try {
        activeWindow.on('windowRectChange', this.windowRectChangeCallback);
        this.windowRectListenerRegistered = true;
      } catch (e) {
        Log.e(TAG, 'Failed to register window rect listener', e);
      }
    }
  }

  private unregisterListeners(): void {
    const registeredWindow: window.Window | null = this.listenerWindow;
    if (this.windowRectListenerRegistered && registeredWindow !== null) {
      try {
        registeredWindow.off('windowRectChange', this.windowRectChangeCallback);
        this.windowRectListenerRegistered = false;
      } catch (e) {
        Log.e(TAG, 'Failed to unregister window rect listener', e);
      }
    }
    if (this.windowSizeListenerRegistered && registeredWindow !== null) {
      try {
        registeredWindow.off('windowSizeChange', this.windowSizeChangeCallback);
        this.windowSizeListenerRegistered = false;
      } catch (e) {
        Log.e(TAG, 'Failed to unregister window size listener', e);
      }
    }
    if (!this.windowRectListenerRegistered && !this.windowSizeListenerRegistered) {
      this.listenerWindow = null;
    }

    if (this.displayChangeListenerRegistered) {
      try {
        display.off('change', this.displayChangeCallback);
        this.displayChangeListenerRegistered = false;
      } catch (e) {
        Log.e(TAG, 'Failed to unregister display change listener', e);
      }
    }
    if (this.displayRemoveListenerRegistered) {
      try {
        display.off('remove', this.displayRemoveCallback);
        this.displayRemoveListenerRegistered = false;
      } catch (e) {
        Log.e(TAG, 'Failed to unregister display remove listener', e);
      }
    }
    if (this.displayAddListenerRegistered) {
      try {
        display.off('add', this.displayAddCallback);
        this.displayAddListenerRegistered = false;
      } catch (e) {
        Log.e(TAG, 'Failed to unregister display add listener', e);
      }
    }
    if (this.foldStatusListenerRegistered) {
      try {
        display.off('foldStatusChange', this.foldStatusChangeCallback);
        this.foldStatusListenerRegistered = false;
      } catch (e) {
        Log.e(TAG, 'Failed to unregister fold status listener', e);
      }
    }
  }

  private handleFoldStatusChanged(status: display.FoldStatus): void {
    if (this.eventSink === null || this.ability === null || this.mainWindow === null) {
      return;
    }
    this.sendSnapshotToSink();
  }

  private handleDisplayChanged(displayId: number): void {
    if (this.eventSink === null || this.ability === null || this.mainWindow === null) {
      return;
    }
    this.sendSnapshotToSink();
  }

  private handleWindowSizeChanged(size: window.Size): void {
    if (this.eventSink === null || this.ability === null || this.mainWindow === null) {
      return;
    }
    this.sendSnapshotToSink();
  }

  private handleWindowRectChanged(options: window.RectChangeOptions): void {
    if (this.eventSink === null || this.ability === null || this.mainWindow === null) {
      return;
    }
    this.sendSnapshotToSink();
  }

  private sendSnapshotIfListening(): void {
    if (this.eventSink === null) {
      return;
    }
    this.sendSnapshotToSink();
  }

  private sendSnapshotToSink(): void {
    const sink: EventSink | null = this.eventSink;
    if (sink === null || this.ability === null || this.mainWindow === null) {
      return;
    }
    const snapshot: Map<string, Object> = this.buildSnapshot();
    sink.success(snapshot);
  }

  private buildSnapshot(): Map<string, Object> {
    if (this.ability === null || this.mainWindow === null) {
      return this.buildUnavailableSnapshot();
    }

    let isFoldable: boolean = false;
    let foldStatus: number = 0;
    let creaseRegion: display.FoldCreaseRegion | null = null;

    try {
      isFoldable = display.isFoldable();
      foldStatus = display.getFoldStatus();
      creaseRegion = display.getCurrentFoldCreaseRegion();
    } catch (e) {
      return this.buildUnavailableSnapshot();
    }

    let windowRect: window.Rect;
    let density: number;

    try {
      const properties: window.WindowProperties = this.mainWindow.getWindowProperties();
      windowRect = properties.windowRect;
      density = display.getDefaultDisplaySync().densityPixels;
    } catch (e) {
      return this.buildUnavailableSnapshot();
    }

    if (windowRect.width <= 0 || windowRect.height <= 0 || !this.isFinitePositive(density)) {
      return this.buildUnavailableSnapshot();
    }

    const creaseCount: number = creaseRegion === null ? 0 : creaseRegion.creaseRects.length;
    const posture: string = FoldStatusMapper.map(foldStatus, creaseCount).posture;
    const features: Array<Map<string, Object>> = this.buildFeatures(creaseRegion, windowRect, density, foldStatus);

    const windowWidth: number = windowRect.width / density;
    const windowHeight: number = windowRect.height / density;

    const capabilities: Map<string, Object> = new Map<string, Object>();
    capabilities.set('foldability', true);
    capabilities.set('posture', true);
    capabilities.set('featureBounds', true);
    capabilities.set('occlusion', false);
    capabilities.set('separation', false);
    capabilities.set('liveUpdates', true);

    const snapshot: Map<string, Object> = new Map<string, Object>();
    snapshot.set('schemaVersion', 1);
    snapshot.set('available', true);
    snapshot.set('isFoldable', isFoldable);
    snapshot.set('posture', posture);
    snapshot.set('windowWidth', windowWidth);
    snapshot.set('windowHeight', windowHeight);
    snapshot.set('devicePixelRatio', density);
    snapshot.set('capabilities', capabilities);
    snapshot.set('features', features);

    return snapshot;
  }

  private buildUnavailableSnapshot(): Map<string, Object> {
    const capabilities: Map<string, Object> = new Map<string, Object>();
    capabilities.set('foldability', false);
    capabilities.set('posture', false);
    capabilities.set('featureBounds', false);
    capabilities.set('occlusion', false);
    capabilities.set('separation', false);
    capabilities.set('liveUpdates', false);

    const features: Array<Map<string, Object>> = new Array<Map<string, Object>>();

    const snapshot: Map<string, Object> = new Map<string, Object>();
    snapshot.set('schemaVersion', 1);
    snapshot.set('available', false);
    snapshot.set('isFoldable', false);
    snapshot.set('posture', 'unknown');
    snapshot.set('windowWidth', 0.0);
    snapshot.set('windowHeight', 0.0);
    snapshot.set('devicePixelRatio', 1.0);
    snapshot.set('capabilities', capabilities);
    snapshot.set('features', features);

    return snapshot;
  }

  private buildFeatures(
    creaseRegion: display.FoldCreaseRegion | null,
    windowRect: window.Rect,
    density: number,
    foldStatus: number,
  ): Array<Map<string, Object>> {
    const features: Array<Map<string, Object>> = new Array<Map<string, Object>>();
    if (creaseRegion === null) {
      return features;
    }

    const windowWidth: number = windowRect.width;
    const windowHeight: number = windowRect.height;

    for (let i: number = 0; i < creaseRegion.creaseRects.length; i++) {
      const rect: window.Rect = creaseRegion.creaseRects[i];
      const localLeft: number = rect.left - windowRect.left;
      const localTop: number = rect.top - windowRect.top;
      const localRight: number = localLeft + rect.width;
      const localBottom: number = localTop + rect.height;

      const left: number = this.maxInt(0, localLeft);
      const top: number = this.maxInt(0, localTop);
      const right: number = this.minInt(windowWidth, localRight);
      const bottom: number = this.minInt(windowHeight, localBottom);

      const width: number = right - left;
      const height: number = bottom - top;

      if (width < 0 || height < 0) {
        continue;
      }
      if (width === 0 && height === 0) {
        continue;
      }
      if (width === 0 && rect.width > 0) {
        continue;
      }
      if (height === 0 && rect.height > 0) {
        continue;
      }

      const axis: string = this.determineAxis(rect.width, rect.height);
      if (axis === 'unknown') {
        continue;
      }
      if (axis === 'vertical' && height === 0) {
        continue;
      }
      if (axis === 'horizontal' && width === 0) {
        continue;
      }

      const feature: Map<string, Object> = new Map<string, Object>();
      feature.set('left', left / density);
      feature.set('top', top / density);
      feature.set('width', width / density);
      feature.set('height', height / density);
      feature.set('axis', axis);
      feature.set('state', FoldStatusMapper.featureState(foldStatus, creaseRegion.creaseRects.length, i));
      feature.set('occlusion', 'unknown');
      feature.set('isSeparating', false);

      features.push(feature);
    }

    return features;
  }

  private determineAxis(width: number, height: number): string {
    if (width === 0 && height > 0) {
      return 'vertical';
    }
    if (height === 0 && width > 0) {
      return 'horizontal';
    }
    if (width > 0 && height > 0) {
      if (width > height) {
        return 'horizontal';
      }
      if (height > width) {
        return 'vertical';
      }
    }
    return 'unknown';
  }

  private isFinitePositive(value: number): boolean {
    return value > 0 && value !== Number.POSITIVE_INFINITY;
  }

  private maxInt(a: number, b: number): number {
    if (a > b) {
      return a;
    }
    return b;
  }

  private minInt(a: number, b: number): number {
    if (a < b) {
      return a;
    }
    return b;
  }
}
