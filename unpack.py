rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    function signedIn() { return request.auth != null; }
    // المدير: دخول بالهاتف فقط
    function isAdmin() {
      return signedIn() && 'phone_number' in request.auth.token
        && exists(/databases/$(db)/documents/admins/$(request.auth.token.phone_number.replace('\\+', '')));
    }
    // الكابتن: دخول بالبريد (هاتف@nemakours.app) ومرتبط بمستند يحمل uid نفسه
    function drv() { return request.auth.token.email.split('@')[0]; }
    function isDriver() {
      return signedIn() && 'email' in request.auth.token
        && exists(/databases/$(db)/documents/drivers/$(drv()))
        && get(/databases/$(db)/documents/drivers/$(drv())).data.uid == request.auth.uid
        && get(/databases/$(db)/documents/drivers/$(drv())).data.status == 'active';
    }

    match /rides/{id} {
      allow create: if signedIn() && request.resource.data.customer == request.auth.uid
        && request.resource.data.status == 'requested';
      allow read: if signedIn() && (resource.data.customer == request.auth.uid || isDriver() || isAdmin());
      allow update: if signedIn() && resource.data.customer == request.auth.uid
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status', 'cancelled', 'rated', 'stars'])
        && (request.resource.data.status == resource.data.status
            || (resource.data.status == 'requested' && request.resource.data.status == 'done'));
      allow update: if isDriver() && (
        (resource.data.status == 'requested' && request.resource.data.status == 'accepted'
          && request.resource.data.driverId == drv())
        || (resource.data.driverId == drv() && request.resource.data.driverId == drv()
          && request.resource.data.status in ['ongoing', 'done']));
      allow update, delete: if isAdmin();
    }
    match /drivers/{d} {
      allow read: if isAdmin() || (signedIn() && 'email' in request.auth.token && d == drv()
        && (resource == null || resource.data.uid == request.auth.uid));
      allow write: if isAdmin();
    }
    match /topups/{d} {
      allow read: if isAdmin() || (isDriver() && resource.data.driverId == drv());
      allow write: if isAdmin();
    }
    match /presence/{d} {
      allow read: if isAdmin();
      allow write: if isAdmin() || (isDriver() && d == drv());
    }
    match /settings/{d} { allow read: if signedIn(); allow write: if isAdmin(); }
    match /admins/{d} {
      allow read: if signedIn() && 'phone_number' in request.auth.token
        && d == request.auth.token.phone_number.replace('\\+', '');
      allow write: if false;
    }
  }
}
