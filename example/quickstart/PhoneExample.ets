import { liteV, ValidateResult } from '@hmkit/validator/lite';
import { mobileRule } from '@hmkit/validator/rules/mobile';

const phone = liteV.string().required('请输入手机号').use(mobileRule);

export function validatePhone(value: string): ValidateResult {
  return phone.validate(value);
}
