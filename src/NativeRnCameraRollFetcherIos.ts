import type { TurboModule } from 'react-native';
import { TurboModuleRegistry } from 'react-native';

export interface Spec extends TurboModule {
  getFileUri(phUri: string): Promise<string>;
}

export default TurboModuleRegistry.getEnforcing<Spec>('RnCameraRollFetcherIos');
