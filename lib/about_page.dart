import 'package:flex/responsive.dart';
import 'package:flex/support_email.dart';
import 'package:flex/l10n/l10n.dart';
import 'package:flex/made_in_new_zealand_badge.dart';
import 'package:flex/settings/whats_new.dart';
import 'package:flex/platform_page_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final info = PackageInfo.fromPlatform();
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(context.l10n.aboutTitle)),
      body: ResponsiveContent(
        maxWidth: 800,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 116),
          children: [
            Padding(
              padding: const EdgeInsets.all(pagePadding),
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: const Image(
                    image: AssetImage('assets/ic_launcher.png'),
                    width: 96,
                    height: 96,
                  ),
                ),
              ),
            ),
            const Center(child: MadeInNewZealandBadge()),
            const SizedBox(height: 12),
            ListTile(
              title: Text(context.l10n.donate),
              leading: const Icon(Icons.favorite_outline),
              subtitle: FutureBuilder(
                future: info,
                builder: (context, snapshot) =>
                    Text(context.l10n.helpSupportProject),
              ),
              onTap: () async {
                const url = 'https://github.com/sponsors/brandonp2412';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.whatsNewAbout),
              subtitle: Text(context.l10n.seeReleaseNotes),
              leading: const Icon(Icons.change_circle_outlined),
              onTap: () => Navigator.of(
                context,
              ).push(FlexPageRoute(builder: (context) => const WhatsNew())),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(context.l10n.versionLabel),
              subtitle: FutureBuilder(
                future: info,
                builder: (context, snapshot) =>
                    Text(snapshot.data?.version ?? "1.0.0"),
              ),
              onTap: () async {
                const url = 'https://github.com/brandonp2412/Flex/releases';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.authorLabel),
              leading: const Icon(Icons.person),
              subtitle: FutureBuilder(
                future: info,
                builder: (context, snapshot) => const Text("Brandon Dick"),
              ),
              onTap: () async {
                const url = 'https://github.com/brandonp2412';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.privacyPolicy),
              leading: const Icon(Icons.privacy_tip_outlined),
              subtitle: Text(context.l10n.privacyPolicyDescription),
              onTap: () async {
                const url =
                    'https://brandonp2412.github.io/Flex/privacy-policy.html';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.licenseLabel),
              leading: const Icon(Icons.balance),
              subtitle: FutureBuilder(
                future: info,
                builder: (context, snapshot) => const Text("MIT"),
              ),
              onTap: () async {
                const url =
                    'https://github.com/brandonp2412/Flex?tab=MIT-1-ov-file#readme';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.sourceCode),
              leading: const Icon(Icons.code),
              subtitle: FutureBuilder(
                future: info,
                builder: (context, snapshot) =>
                    Text(context.l10n.sourceCodeDescription),
              ),
              onTap: () async {
                const url = 'https://github.com/brandonp2412/Flex';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.leaveReview),
              leading: const Icon(Icons.reviews_outlined),
              subtitle: Text(context.l10n.leaveReviewDescription),
              onTap: () async {
                const url =
                    'https://play.google.com/store/apps/details?id=com.presley.flexify';
                await launchUrlString(url);
              },
            ),
            ListTile(
              title: Text(context.l10n.reportBug),
              leading: const Icon(Icons.bug_report),
              subtitle: Text(context.l10n.reportBugDescription),
              onTap: () async {
                final version = (await info).version;
                final url = buildSupportEmail(
                  subject: 'Flex bug report',
                  body: 'App version: $version',
                ).toString();
                await launchUrlString(url);
              },
            ),
          ],
        ),
      ),
    );
  }
}
