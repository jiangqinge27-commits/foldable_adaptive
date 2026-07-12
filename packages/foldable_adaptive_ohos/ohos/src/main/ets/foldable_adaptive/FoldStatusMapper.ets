export class FoldStatusMappingResult {
  posture: string;

  constructor(posture: string) {
    this.posture = posture;
  }
}

export class FoldStatusMapper {
  static map(foldStatus: number, creaseCount: number): FoldStatusMappingResult {
    let posture: string = 'unknown';

    if (foldStatus === 0) {
      posture = 'unknown';
    } else if (foldStatus === 2 || foldStatus === 12) {
      posture = 'folded';
    } else if (
      foldStatus === 3 ||
      foldStatus === 21 ||
      foldStatus === 22 ||
      foldStatus === 13 ||
      foldStatus === 23
    ) {
      posture = 'halfOpened';
    } else if (foldStatus === 11) {
      posture = 'flat';
    } else if (foldStatus === 1) {
      if (creaseCount >= 2) {
        posture = 'folded';
      } else {
        posture = 'flat';
      }
    } else {
      posture = 'unknown';
    }

    return new FoldStatusMappingResult(posture);
  }

  static featureState(foldStatus: number, creaseCount: number, creaseIndex: number): string {
    if (creaseIndex < 0 || creaseIndex >= creaseCount || creaseIndex >= 2) {
      return 'unknown';
    }

    if (foldStatus === 0) {
      return 'unknown';
    }
    if (foldStatus === 1) {
      if (creaseCount >= 2 && creaseIndex === 1) {
        return 'folded';
      }
      return 'flat';
    }
    if (foldStatus === 2) {
      return 'folded';
    }
    if (foldStatus === 3) {
      if (creaseCount >= 2 && creaseIndex === 1) {
        return 'folded';
      }
      return 'halfOpened';
    }
    if (foldStatus === 11) {
      return 'flat';
    }
    if (foldStatus === 21) {
      return creaseIndex === 0 ? 'flat' : 'halfOpened';
    }
    if (foldStatus === 12) {
      return creaseIndex === 0 ? 'folded' : 'flat';
    }
    if (foldStatus === 22) {
      return creaseIndex === 0 ? 'folded' : 'halfOpened';
    }
    if (foldStatus === 13) {
      return creaseIndex === 0 ? 'halfOpened' : 'flat';
    }
    if (foldStatus === 23) {
      return 'halfOpened';
    }
    return 'unknown';
  }
}
