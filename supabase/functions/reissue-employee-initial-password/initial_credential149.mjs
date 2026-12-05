// Matches the initial credential format already accepted by Android/iOS/Web.
// Rejection sampling, 14 random characters (~82 bits); never persisted or logged.
export function newInitialCredential149() {
 const alphabet='ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
 let value='SKO-B-';
 while(value.length<20){
  const byte=crypto.getRandomValues(new Uint8Array(1))[0];
  if(byte<256-(256%alphabet.length))value+=alphabet[byte%alphabet.length];
 }
 return value;
}
