import { generateKeyPairSync, createPrivateKey, createPublicKey, sign } from 'node:crypto';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const b64 = s => Buffer.from(s, 'base64url').toString('base64');
const [mode, a, b] = process.argv.slice(2);
if (mode === 'keygen') {
  const { privateKey, publicKey } = generateKeyPairSync('rsa', { modulusLength: 3072 });
  writeFileSync(join(a, 'private.pem'), privateKey.export({ type: 'pkcs8', format: 'pem' }));
  const jwk = publicKey.export({ format: 'jwk' });
  writeFileSync(join(a, 'update-key.xml'), `<RSAKeyValue><Modulus>${b64(jwk.n)}</Modulus><Exponent>${b64(jwk.e)}</Exponent></RSAKeyValue>`);
} else if (mode === 'sign') {
  const key = createPrivateKey(readFileSync(a));
  process.stdout.write(sign('sha256', readFileSync(b), key).toString('base64'));
}
