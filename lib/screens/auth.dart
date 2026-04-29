import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() {
    return _AuthScreenState();
  }
}

class _AuthScreenState extends State<AuthScreen> {
  final supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  bool _isLogin = true;
  var _isLoading = false;
  var _enteredEmail = '';
  var _enteredPass = '';

  void _submit() async {
    final isVlaid = _formKey.currentState!.validate();

    if (!isVlaid) {
      return;
    }
    _formKey.currentState!.save();
    print(_enteredEmail);
    print(_enteredPass);
    try {
      setState(() => _isLoading = true);
      if (_isLogin) {
        final AuthResponse res = await supabase.auth.signInWithPassword(
          email: _enteredEmail,
          password: _enteredPass,
        );
        final Session? session = res.session;
        final User? user = res.user;
        print(session);
        print(user);
      } else {
        final AuthResponse res = await supabase.auth.signUp(
          email: _enteredEmail,
          password: _enteredPass,
        );
        final Session? session = res.session;
        final User? userData = res.user;
        print(session);
        print(userData);
      }
    } on AuthException catch (error) {
      //if (error.code == 'email-already-in-use') {}
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    //bool isShortScreen = MediaQuery.of(context).size.height < 700;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              alignment: AlignmentGeometry.topCenter,
              children: [
                ClipPath(
                  clipper: WavySection(),
                  child: Container(
                    width: double.infinity,
                    height: 350,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                Image.asset("assets/images/groomLogo.png"),
                Positioned(
                  bottom: 18,
                  child: Text(
                    _isLogin ? "Sign In" : "Sign Up",
                    style: GoogleFonts.alatsi(fontSize: 45, fontWeight: .bold),
                  ),
                ),
              ],
            ),
            Container(
              margin: EdgeInsets.only(
                left: 50,
                right: 50,
                top: MediaQuery.of(context).size.height * 0.025,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: .spaceEvenly,
                  children: [
                    TextFormField(
                      keyboardType: .emailAddress,
                      autocorrect: false,
                      textCapitalization: .none,
                      decoration: InputDecoration(
                        label: const Text("Email Address"),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),

                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty ||
                            !value.contains('@')) {
                          return "Please enter a valid email address.";
                        }
                        return null;
                      },
                      onSaved: (value) {
                        _enteredEmail = value!;
                      },
                    ),
                    SizedBox(height: 25),
                    TextFormField(
                      obscureText: true,
                      autocorrect: false,
                      decoration: InputDecoration(
                        label: const Text("Password"),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 6) {
                          return "Password must be atleast 6 caracters long.";
                        }
                        return null;
                      },
                      onSaved: (value) {
                        _enteredPass = value!;
                      },
                    ),
                    SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        padding: EdgeInsets.symmetric(horizontal: 35),
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimary,
                      ),
                      child: _isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isLogin ? "Login" : "Sign Up"),
                    ),
                    SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _isLogin = !_isLogin;
                        });
                      },
                      child: Text(
                        _isLogin
                            ? "First Time? Create an Account"
                            : "Already Have an Account",
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WavySection extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    Path path = Path();

    path.lineTo(0, size.height);

    path.quadraticBezierTo(
      size.width * 0.5, // control point X
      size.height * 0.45, // control point Y
      size.width, // end point X
      size.height, // end point Y
    );

    path.lineTo(size.width, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) {
    return false;
  }
}
