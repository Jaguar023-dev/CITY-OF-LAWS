using UnityEngine;
using UnityEngine.InputSystem;

/// <summary>
/// Camera-relative movement for Jaguar. The left side of the screen acts as a
/// virtual movement stick; keyboard and gamepad remain available in the Editor.
/// Uses the new Input System on Android and desktop.
/// </summary>
[RequireComponent(typeof(CharacterController))]
public sealed class MwangazaThirdPersonController : MonoBehaviour
{
    [SerializeField] private Transform cameraTransform;
    [SerializeField, Min(0.1f)] private float walkSpeed = 4.2f;
    [SerializeField, Min(0.1f)] private float sprintSpeed = 6.2f;
    [SerializeField, Min(0.01f)] private float turnSharpness = 12f;
    [SerializeField] private float gravity = -22f;
    [SerializeField] private float touchRadiusPixels = 115f;

    private CharacterController characterController;
    private Animator characterAnimator;
    private Vector2 moveInput;
    private int moveFingerId = -1;
    private int sprintFingerId = -1;
    private Vector2 moveFingerOrigin;
    private float verticalSpeed;
    private readonly int speedParameter = Animator.StringToHash("Speed");
    private bool hasSpeedParameter;
    private bool hasDirectionParameter;
    private GUIStyle touchControlStyle;
    private readonly int directionParameter = Animator.StringToHash("Direction");

    private void Awake()
    {
        characterController = GetComponent<CharacterController>();
        if (cameraTransform == null && Camera.main != null)
            cameraTransform = Camera.main.transform;
        TryBindAnimator();
    }

    private void Update()
    {
        TryBindAnimator();
        ReadMovementInput();

        Vector3 forward = cameraTransform != null ? cameraTransform.forward : transform.forward;
        Vector3 right = cameraTransform != null ? cameraTransform.right : transform.right;
        forward.y = 0f;
        right.y = 0f;
        forward.Normalize();
        right.Normalize();

        Vector3 direction = Vector3.ClampMagnitude(forward * moveInput.y + right * moveInput.x, 1f);
        bool keyboardSprint = Keyboard.current != null && Keyboard.current.leftShiftKey.isPressed;
        bool sprinting = sprintFingerId != -1 || keyboardSprint;
        float speed = sprinting ? sprintSpeed : walkSpeed;

        if (characterController.isGrounded && verticalSpeed < 0f)
            verticalSpeed = -2f;
        verticalSpeed += gravity * Time.deltaTime;

        Vector3 velocity = direction * speed;
        velocity.y = verticalSpeed;
        characterController.Move(velocity * Time.deltaTime);

        if (direction.sqrMagnitude > 0.001f)
        {
            Quaternion targetRotation = Quaternion.LookRotation(direction, Vector3.up);
            transform.rotation = Quaternion.Slerp(transform.rotation, targetRotation, turnSharpness * Time.deltaTime);
        }

        if (characterAnimator != null)
        {
            if (hasSpeedParameter)
                characterAnimator.SetFloat(speedParameter, direction.magnitude > 0.05f ? (sprinting ? 1f : 0.65f) : 0f, 0.12f, Time.deltaTime);
            if (hasDirectionParameter)
            {
                Vector3 localDirection = transform.InverseTransformDirection(direction);
                characterAnimator.SetFloat(directionParameter, Mathf.Clamp(localDirection.x, -1f, 1f), 0.12f, Time.deltaTime);
            }
        }
    }

    private void TryBindAnimator()
    {
        if (characterAnimator != null)
            return;
        characterAnimator = GetComponentInChildren<Animator>(true);
        if (characterAnimator == null)
            return;

        foreach (var parameter in characterAnimator.parameters)
        {
            if (parameter.nameHash == speedParameter && parameter.type == AnimatorControllerParameterType.Float)
                hasSpeedParameter = true;
            if (parameter.nameHash == directionParameter && parameter.type == AnimatorControllerParameterType.Float)
                hasDirectionParameter = true;
        }
        characterAnimator.applyRootMotion = false;
    }

    private void ReadMovementInput()
    {
        var touchscreen = Touchscreen.current;
        if (touchscreen != null)
        {
            foreach (var touch in touchscreen.touches)
            {
                int id = touch.touchId.ReadValue();
                Vector2 position = touch.position.ReadValue();

                // Bottom-right RUN control; keep this finger separate from camera look.
                bool inSprintZone = position.x >= Screen.width * 0.72f && position.y <= 165f;
                if (touch.press.wasPressedThisFrame && sprintFingerId == -1 && inSprintZone)
                    sprintFingerId = id;
                if (id == sprintFingerId && (touch.press.wasReleasedThisFrame || !touch.press.isPressed))
                    sprintFingerId = -1;

                if (touch.press.wasPressedThisFrame && moveFingerId == -1 && position.x <= Screen.width * 0.48f)
                {
                    moveFingerId = id;
                    moveFingerOrigin = position;
                }

                if (id != moveFingerId)
                    continue;

                if (touch.press.wasReleasedThisFrame || !touch.press.isPressed)
                {
                    moveFingerId = -1;
                    moveInput = Vector2.zero;
                    continue;
                }

                Vector2 displacement = (position - moveFingerOrigin) / Mathf.Max(1f, touchRadiusPixels);
                moveInput = Vector2.ClampMagnitude(displacement, 1f);
            }
        }

        if (moveFingerId != -1)
            return;

        Vector2 keyboardInput = Vector2.zero;
        if (Keyboard.current != null)
        {
            if (Keyboard.current.aKey.isPressed || Keyboard.current.leftArrowKey.isPressed) keyboardInput.x -= 1f;
            if (Keyboard.current.dKey.isPressed || Keyboard.current.rightArrowKey.isPressed) keyboardInput.x += 1f;
            if (Keyboard.current.sKey.isPressed || Keyboard.current.downArrowKey.isPressed) keyboardInput.y -= 1f;
            if (Keyboard.current.wKey.isPressed || Keyboard.current.upArrowKey.isPressed) keyboardInput.y += 1f;
        }

        if (Gamepad.current != null && Gamepad.current.leftStick.ReadValue().sqrMagnitude > keyboardInput.sqrMagnitude)
            keyboardInput = Gamepad.current.leftStick.ReadValue();

        moveInput = Vector2.ClampMagnitude(keyboardInput, 1f);
    }

    private void OnGUI()
    {
        if (!Application.isMobilePlatform)
            return;

        if (touchControlStyle == null)
        {
            touchControlStyle = new GUIStyle(GUI.skin.box)
            {
                alignment = TextAnchor.MiddleCenter,
                fontSize = Mathf.Clamp(Screen.width / 42, 15, 23),
                fontStyle = FontStyle.Bold,
                normal = { textColor = Color.white }
            };
        }

        // Draw in OnGUI's top-left coordinate system.
        float joystickSize = Mathf.Clamp(Screen.width * 0.25f, 100f, 142f);
        float joystickX = 28f;
        float joystickY = Screen.height - joystickSize - 34f;
        Color previous = GUI.color;

        GUI.color = new Color(0.08f, 0.12f, 0.16f, 0.42f);
        GUI.Box(new Rect(joystickX, joystickY, joystickSize, joystickSize), "MOVE", touchControlStyle);
        float knobSize = joystickSize * 0.34f;
        Vector2 knobOffset = moveInput * (joystickSize * 0.28f);
        GUI.color = new Color(0.22f, 0.72f, 0.88f, 0.72f);
        GUI.Box(new Rect(joystickX + (joystickSize - knobSize) * 0.5f + knobOffset.x,
            joystickY + (joystickSize - knobSize) * 0.5f - knobOffset.y, knobSize, knobSize), GUIContent.none, touchControlStyle);

        float runSize = Mathf.Clamp(Screen.width * 0.19f, 84f, 112f);
        Rect runRect = new Rect(Screen.width - runSize - 28f, Screen.height - runSize - 34f, runSize, runSize);
        GUI.color = sprintFingerId != -1
            ? new Color(0.12f, 0.72f, 0.34f, 0.88f)
            : new Color(0.08f, 0.12f, 0.16f, 0.58f);
        GUI.Box(runRect, "RUN", touchControlStyle);
        GUI.color = previous;
    }

    public void SetCamera(Transform cameraRig)
    {
        cameraTransform = cameraRig;
    }
}
