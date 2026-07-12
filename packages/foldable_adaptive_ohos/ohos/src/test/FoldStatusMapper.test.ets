import { describe, it, expect } from '@ohos/hypium';
import { FoldStatusMapper, FoldStatusMappingResult } from '../main/ets/foldable_adaptive/FoldStatusMapper';

class TestRow {
  foldStatus: number;
  creaseCount: number;
  expectedPosture: string;

  constructor(foldStatus: number, creaseCount: number, expectedPosture: string) {
    this.foldStatus = foldStatus;
    this.creaseCount = creaseCount;
    this.expectedPosture = expectedPosture;
  }
}

export default function foldStatusMapperTest(): void {
  describe('FoldStatusMapperTest', (): void => {
    it('maps every fold status value to the correct posture', 0, (): void => {
      const table: Array<TestRow> = [
        new TestRow(0, 0, 'unknown'),
        new TestRow(0, 1, 'unknown'),
        new TestRow(0, 2, 'unknown'),

        new TestRow(2, 0, 'folded'),
        new TestRow(2, 1, 'folded'),
        new TestRow(2, 2, 'folded'),

        new TestRow(3, 0, 'halfOpened'),
        new TestRow(3, 1, 'halfOpened'),
        new TestRow(3, 2, 'halfOpened'),

        new TestRow(11, 0, 'flat'),
        new TestRow(11, 1, 'flat'),
        new TestRow(11, 2, 'flat'),

        new TestRow(12, 0, 'folded'),
        new TestRow(12, 1, 'folded'),
        new TestRow(12, 2, 'folded'),

        new TestRow(21, 0, 'halfOpened'),
        new TestRow(21, 1, 'halfOpened'),
        new TestRow(21, 2, 'halfOpened'),

        new TestRow(22, 0, 'halfOpened'),
        new TestRow(22, 1, 'halfOpened'),
        new TestRow(22, 2, 'halfOpened'),

        new TestRow(13, 0, 'halfOpened'),
        new TestRow(13, 1, 'halfOpened'),
        new TestRow(13, 2, 'halfOpened'),

        new TestRow(23, 0, 'halfOpened'),
        new TestRow(23, 1, 'halfOpened'),
        new TestRow(23, 2, 'halfOpened'),

        new TestRow(1, 0, 'flat'),
        new TestRow(1, 1, 'flat'),
        new TestRow(1, 2, 'folded'),
        new TestRow(1, 3, 'folded'),

        new TestRow(-1, 0, 'unknown'),
        new TestRow(-1, 1, 'unknown'),
        new TestRow(-1, 2, 'unknown'),

        new TestRow(4, 0, 'unknown'),
        new TestRow(4, 1, 'unknown'),
        new TestRow(4, 2, 'unknown'),

        new TestRow(99, 0, 'unknown'),
        new TestRow(99, 1, 'unknown'),
        new TestRow(99, 2, 'unknown'),
      ];

      for (let i: number = 0; i < table.length; i++) {
        const row: TestRow = table[i];
        const result: FoldStatusMappingResult = FoldStatusMapper.map(row.foldStatus, row.creaseCount);
        expect(result.posture).assertEqual(row.expectedPosture);
      }
    });

    it('maps dual-hinge feature states without copying the overall posture', 0, (): void => {
      expect(FoldStatusMapper.featureState(1, 1, 0)).assertEqual('flat');
      expect(FoldStatusMapper.featureState(3, 1, 0)).assertEqual('halfOpened');
      expect(FoldStatusMapper.featureState(1, 1, 1)).assertEqual('unknown');

      const table: Array<TestRow> = [
        new TestRow(1, 0, 'flat'),
        new TestRow(1, 1, 'folded'),
        new TestRow(2, 0, 'folded'),
        new TestRow(2, 1, 'folded'),
        new TestRow(3, 0, 'halfOpened'),
        new TestRow(3, 1, 'folded'),
        new TestRow(11, 0, 'flat'),
        new TestRow(11, 1, 'flat'),
        new TestRow(21, 0, 'flat'),
        new TestRow(21, 1, 'halfOpened'),
        new TestRow(12, 0, 'folded'),
        new TestRow(12, 1, 'flat'),
        new TestRow(22, 0, 'folded'),
        new TestRow(22, 1, 'halfOpened'),
        new TestRow(13, 0, 'halfOpened'),
        new TestRow(13, 1, 'flat'),
        new TestRow(23, 0, 'halfOpened'),
        new TestRow(23, 1, 'halfOpened'),
        new TestRow(0, 0, 'unknown'),
        new TestRow(99, 0, 'unknown'),
        new TestRow(23, 2, 'unknown'),
      ];

      for (let i: number = 0; i < table.length; i++) {
        const row: TestRow = table[i];
        const state: string = FoldStatusMapper.featureState(row.foldStatus, 2, row.creaseCount);
        expect(state).assertEqual(row.expectedPosture);
      }
    });
  });
}
