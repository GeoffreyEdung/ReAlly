import 'package:really/components/constants/user_type.dart';

class ComplianceAgreements {
  static const String currentVersion = "1.0.0";
  // Sign Wrangler Agreement
  static const String signWranglerAgreement = '''
By checking the box, I confirm that:

• I am an independent contractor, not an employee of ReAlly.

• I am responsible for my own vehicle, insurance, fuel, and expenses.

• I have a valid driver's license, registration, and required insurance.

• I will follow all traffic laws and safety rules while using the platform.

• ReAlly is not responsible for accidents, damage, tickets, or violations.

• Work is optional and not guaranteed, and I choose when and if I accept assignments.

• ReAlly may update terms, and continued use of the platform means I accept updated terms.
''';

  // Ally Agreement
  static const String allyAgreement = '''
By checking the box, I confirm that:

• I am an independent contractor and not an employee of ReAlly.

• I agree to complete any accepted assignments to the best of my professional ability.

• All bookings, payments, and communication related to ReAlly clients must be processed through the ReAlly platform.

• Any client, lead, or contact generated through ReAlly remains a ReAlly client for three (3) years, and I agree not to bypass, solicit, or accept direct work outside the platform during that time.

• I understand I am representing ReAlly while working assignments, and professional behavior, communication, and attire are required.

• I am responsible for my own equipment, transportation, insurance, and any business-related expenses.

• ReAlly may update platform terms and continuing use means I accept those updates.

• ReAlly reserves the right to suspend or terminate access to the platform at any time.
''';

  // Broker Agreement
  static const String brokerAgreement = '''
By checking the box, I confirm that:

• I agree to use the ReAlly platform to request, schedule, and manage services.

• All communication, payments, and booking activity for ReAlly services will be completed through the ReAlly app/platform.

• I agree to provide accurate property details, access instructions, and timelines to ensure the photographer/videographer can complete the assignment.

• I understand that missed appointments, schedule changes, or cancellations may result in fees as outlined in ReAlly policies.

• Any photographer, videographer, or contact introduced or facilitated through ReAlly remains a ReAlly service provider and may not be hired, contacted, or solicited directly outside the platform for three (3) years.

• I agree to treat ReAlly contractors with professionalism, respect, and clear communication.

• ReAlly may update terms, and continued use of the platform constitutes acceptance of those updates.

• ReAlly reserves the right to suspend or terminate access to the platform at any time if terms are violated.
''';

  // Billing & Fee Agreement (for Allies)
  static const String billingFeeAgreement = '''
By checking the box, I confirm that:

• All payments for services must be processed through the ReAlly platform. Cash, direct payment, or separate invoicing outside the platform is not permitted.

• Service providers ("Allies") may set their own pricing for their services within the platform.

• ReAlly will deduct a 10% platform fee from each assignment when the Broker books an Ally they have saved as "My Ally."

• ReAlly will deduct a 20% platform fee on any assignment where the Broker:
  - Books an Ally they have not saved as "My Ally," or
  - Uses the automated/random assignment option.

• ReAlly provides sign installation and removal services to Brokers as part of the platform experience. A \$59 service charge will be automatically deducted from the Ally payout when signage installation/removal is included as part of the assignment.

• This signage service charge is a built-in platform cost and may not be listed, billed, or displayed as an additional fee to the Broker.

• ReAlly may update billing terms or fee structures with notice, and continued use of the platform constitutes acceptance of updated terms.

• Brokers and Allies agree that any client, contact, or booking facilitated through ReAlly remains connected to the platform and must be processed through ReAlly.
''';

  // Sign Wrangler Billing Agreement
  static const String signWranglerBillingAgreement = '''
By checking the box, I confirm that:

• I understand that compensation for sign installation and sign removal ranges from \$10–\$20 per task, depending on assignment details and location.

• A sign installation and a sign removal are considered separate tasks and may be compensated individually.

• Payment will be processed only through the ReAlly platform after the job is completed.

• I must upload clear photographic proof of installation or removal through the app to receive payment.

• No cash payments or outside billing arrangements are permitted; all work must be tracked and processed through ReAlly.

• Job availability, frequency, and assignment types are not guaranteed and may vary based on demand.

• ReAlly may update compensation ranges, billing schedules, or platform processes, and continued use of the platform constitutes acceptance of updated terms.

• ReAlly may suspend or terminate access to the platform if terms are violated or work does not meet quality or professionalism expectations.
''';

  // Ad Sales Rep Agreement
  static const String adSalesRepAgreement = '''
By checking the box, I confirm that:

• I am an independent contractor, not an employee of ReAlly.

• I agree to represent ReAlly professionally when selling ad space.

• I understand compensation is based on completed and verified ad sales through the platform.

• ReAlly reserves the right to review and approve all advertisements before they are published.

• ReAlly may update platform terms and continuing use means I accept those updates.
''';

  static String getForType(UserType type) {
    switch (type) {
      case UserType.broker:
        return brokerAgreement;
      case UserType.ally:
        return allyAgreement;
      case UserType.signWrangler:
        return signWranglerAgreement;
      case UserType.adSalesRep:
        return adSalesRepAgreement;
      default:
        return brokerAgreement;
    }
  }
}
